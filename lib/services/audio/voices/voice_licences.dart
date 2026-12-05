import 'package:flutter/foundation.dart';

import 'voice_catalog.dart';

/// Adds the notices for the downloadable voices to Settings > Open-source
/// licences: each voice pack, and the eSpeak NG pronunciation data they
/// share.
void registerVoiceLicences() {
  LicenseRegistry.addLicense(() async* {
    for (final pack in VoiceCatalog.all) {
      yield LicenseEntryWithLineBreaks(
        [pack.name],
        'This optional voice is downloaded on request from ${pack.sourceUrl} '
        '(as converted for sherpa-onnx by k2-fsa).\n\n'
        '${pack.credit}.\n\n'
        'Licence: ${pack.licence}.${_licenceLinks(pack.licence)}',
      );
    }
    yield const LicenseEntryWithLineBreaks(
      ['eSpeak NG data'],
      'Downloaded voices use pronunciation data from eSpeak NG, which is '
      'downloaded with them: https://github.com/espeak-ng/espeak-ng\n\n'
      'Copyright (C) 2005 to 2015 Jonathan Duddington, 2015 to 2024 Reece H. '
      'Dunn and contributors.\n\n'
      'eSpeak NG is free software: you can redistribute it and/or modify it '
      'under the terms of the GNU General Public License as published by the '
      'Free Software Foundation, either version 3 of the License, or (at your '
      'option) any later version. It is distributed in the hope that it will '
      'be useful, but WITHOUT ANY WARRANTY; without even the implied warranty '
      'of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See '
      'https://www.gnu.org/licenses/gpl-3.0.html. Its source code is at the '
      'address above.',
    );
  });
}

String _licenceLinks(String licence) => [
  if (licence.contains('Apache')) '\nApache License 2.0: https://www.apache.org/licenses/LICENSE-2.0',
  if (licence.contains('MIT')) '\nMIT License: https://opensource.org/license/mit',
  if (licence.contains('CC BY 4.0')) '\nCC BY 4.0: https://creativecommons.org/licenses/by/4.0/',
].join();
