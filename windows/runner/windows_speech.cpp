#include "windows_speech.h"

#include <flutter/standard_method_codec.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Media.Core.h>
#include <winrt/Windows.Media.SpeechSynthesis.h>
#include <winrt/Windows.Storage.Streams.h>

#include <chrono>
#include <cstdint>
#include <optional>
#include <string>
#include <thread>
#include <utility>
#include <vector>

namespace {

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;
using winrt::Windows::Media::Core::SpeechCue;
using winrt::Windows::Media::SpeechSynthesis::SpeechSynthesizer;
using winrt::Windows::Storage::Streams::DataReader;

// A synthesis on its way back to the platform thread.
struct Reply {
  std::unique_ptr<flutter::MethodResult<EncodableValue>> result;
  std::optional<EncodableValue> value;
  std::string error;
};

EncodableValue Synthesize(const std::string& text, const std::string& locale,
                          const std::string& voice_name, double rate) {
  SpeechSynthesizer synth;
  // The voice asked for by name; otherwise the same voice flutter_tts picks
  // for a language: the last one listed.
  const winrt::hstring wanted = winrt::to_hstring(locale);
  const winrt::hstring named = winrt::to_hstring(voice_name);
  bool found = false;
  for (auto const& voice : SpeechSynthesizer::AllVoices()) {
    if (!named.empty() &&
        _wcsicmp(voice.DisplayName().c_str(), named.c_str()) == 0) {
      synth.Voice(voice);
      found = true;
      break;
    }
  }
  for (auto const& voice : SpeechSynthesizer::AllVoices()) {
    if (found) break;
    if (_wcsicmp(voice.Language().c_str(), wanted.c_str()) == 0) {
      synth.Voice(voice);
    }
  }
  synth.Options().SpeakingRate(rate);
  synth.Options().IncludeWordBoundaryMetadata(true);
  auto stream = synth.SynthesizeTextToStreamAsync(winrt::to_hstring(text)).get();

  EncodableList words;
  for (auto const& track : stream.TimedMetadataTracks()) {
    if (track.Id() != L"SpeechWord") continue;
    for (auto const& cue : track.Cues()) {
      auto word = cue.try_as<SpeechCue>();
      if (!word || !word.StartPositionInInput()) continue;
      const auto ms = std::chrono::duration_cast<std::chrono::milliseconds>(
                          word.StartTime())
                          .count();
      words.push_back(EncodableValue(
          EncodableList{EncodableValue(static_cast<int32_t>(ms)),
                        EncodableValue(word.StartPositionInInput().Value())}));
    }
  }

  const auto size = static_cast<uint32_t>(stream.Size());
  std::vector<uint8_t> audio(size);
  DataReader reader(stream.GetInputStreamAt(0));
  reader.LoadAsync(size).get();
  reader.ReadBytes(audio);

  return EncodableValue(EncodableMap{
      {EncodableValue("audio"), EncodableValue(std::move(audio))},
      {EncodableValue("words"), EncodableValue(std::move(words))},
  });
}

// Runs on its own thread: WinRT's blocking get() isn't allowed on the
// platform (UI) thread.
void Run(HWND window, UINT message, Reply* reply, std::string text,
         std::string locale, std::string voice, double rate) {
  winrt::init_apartment(winrt::apartment_type::multi_threaded);
  try {
    reply->value = Synthesize(text, locale, voice, rate);
  } catch (winrt::hresult_error const& e) {
    reply->error = winrt::to_string(e.message());
  } catch (std::exception const& e) {
    reply->error = e.what();
  }
  winrt::uninit_apartment();
  // If the window is gone the app is closing and nothing is waiting for the
  // reply; it is left alone rather than answered after the engine.
  PostMessage(window, message, 0, reinterpret_cast<LPARAM>(reply));
}

template <typename T>
const T* Arg(const EncodableMap& args, const char* key) {
  auto it = args.find(EncodableValue(key));
  return it == args.end() ? nullptr : std::get_if<T>(&it->second);
}

}  // namespace

WindowsSpeech::WindowsSpeech(flutter::BinaryMessenger* messenger, HWND window)
    : window_(window),
      reply_message_(RegisterWindowMessage(L"JustEchoWindowsSpeechReply")) {
  channel_ = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      messenger, "just_echo/windows_speech",
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() != "synthesize") {
      result->NotImplemented();
      return;
    }
    const auto* args = std::get_if<EncodableMap>(call.arguments());
    const auto* text = args ? Arg<std::string>(*args, "text") : nullptr;
    const auto* locale = args ? Arg<std::string>(*args, "locale") : nullptr;
    const auto* rate = args ? Arg<double>(*args, "rate") : nullptr;
    const auto* voice = args ? Arg<std::string>(*args, "voice") : nullptr;
    if (!text || !locale || !rate) {
      result->Error("bad-args", "synthesize needs text, locale and rate");
      return;
    }
    auto* reply = new Reply{std::move(result)};
    std::thread(Run, window_, reply_message_, reply, *text, *locale,
                voice ? *voice : std::string(), *rate)
        .detach();
  });
}

WindowsSpeech::~WindowsSpeech() { channel_->SetMethodCallHandler(nullptr); }

bool WindowsSpeech::HandleMessage(UINT message, LPARAM lparam) {
  if (message != reply_message_) return false;
  std::unique_ptr<Reply> reply(reinterpret_cast<Reply*>(lparam));
  if (reply->value) {
    reply->result->Success(*reply->value);
  } else {
    reply->result->Error("synthesis-failed", reply->error);
  }
  return true;
}
