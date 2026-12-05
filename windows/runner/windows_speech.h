#ifndef RUNNER_WINDOWS_SPEECH_H_
#define RUNNER_WINDOWS_SPEECH_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <memory>

// Speech synthesis with word timings, which flutter_tts doesn't report on
// Windows. Dart plays the audio itself and highlights each word from the
// playback position (lib/services/audio/windows_speech.dart).
//
// Channel "just_echo/windows_speech", method "synthesize" with
// {text, locale, rate, voice?} returns {audio: WAV bytes, words: [[ms,
// offset], ...]}, where offset is the UTF-16 index in text of the word
// starting at ms. voice is a display name; without it (or if it isn't
// installed) the locale picks the voice.
class WindowsSpeech {
 public:
  // Replies are delivered through |window|'s message queue.
  WindowsSpeech(flutter::BinaryMessenger* messenger, HWND window);
  ~WindowsSpeech();

  // Call from the window procedure. Returns true if |message| was a finished
  // synthesis, which it then answers on this (the platform) thread.
  bool HandleMessage(UINT message, LPARAM lparam);

 private:
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  HWND window_;
  UINT reply_message_;
};

#endif  // RUNNER_WINDOWS_SPEECH_H_
