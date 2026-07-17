import 'package:flutter/widgets.dart';

/// Central icon vocabulary — modern, professional **Lucide** glyphs.
///
/// The Lucide font (`assets/fonts/lucide.ttf`, declared in pubspec) is bundled
/// directly and referenced via the base `IconData` constructor. We deliberately
/// avoid the `lucide_icons`/`font_awesome_flutter` packages because they
/// subclass `IconData`, which this Flutter SDK forbids (IconData is final).
/// These render with the standard `Icon(...)` widget.
class AppIcons {
  const AppIcons._();

  static const String _f = 'Lucide';

  // Brand / roles
  static const IconData logo = IconData(0xf505, fontFamily: _f); // stethoscope
  static const IconData admin = IconData(0xf4bf, fontFamily: _f); // shield
  static const IconData receptionist = IconData(0xf353, fontFamily: _f); // headphones
  static const IconData doctor = IconData(0xf505, fontFamily: _f); // stethoscope
  static const IconData patient = IconData(0xf564, fontFamily: _f); // user

  // Auth fields
  static const IconData email = IconData(0xf3b4, fontFamily: _f); // mail
  static const IconData password = IconData(0xf3ae, fontFamily: _f); // lock
  static const IconData eye = IconData(0xf29c, fontFamily: _f);
  static const IconData eyeOff = IconData(0xf29d, fontFamily: _f);
  static const IconData login = IconData(0xf3af, fontFamily: _f); // logIn
  static const IconData logout = IconData(0xf3b0, fontFamily: _f); // logOut

  // Navigation
  static const IconData dashboard = IconData(0xf389, fontFamily: _f); // layoutDashboard
  static const IconData newToken = IconData(0xf45f, fontFamily: _f); // plusCircle
  static const IconData queue = IconData(0xf39c, fontFamily: _f); // listChecks
  static const IconData doctors = IconData(0xf505, fontFamily: _f); // stethoscope
  static const IconData staff = IconData(0xf574, fontFamily: _f); // users
  static const IconData reports = IconData(0xf187, fontFamily: _f); // barChart3
  static const IconData settings = IconData(0xf4b9, fontFamily: _f);

  // Stats
  static const IconData ticket = IconData(0xf539, fontFamily: _f);
  static const IconData waiting = IconData(0xf362, fontFamily: _f); // hourglass
  static const IconData completed = IconData(0xf1f1, fontFamily: _f); // checkCircle2
  static const IconData clock = IconData(0xf221, fontFamily: _f);
  static const IconData noShow = IconData(0xf572, fontFamily: _f); // userX

  // Token form / details
  static const IconData person = IconData(0xf564, fontFamily: _f); // user
  static const IconData phone = IconData(0xf440, fontFamily: _f);
  static const IconData search = IconData(0xf4ad, fontFamily: _f);
  static const IconData edit = IconData(0xf43d, fontFamily: _f); // pencil
  static const IconData cancel = IconData(0xf182, fontFamily: _f); // ban
  static const IconData restore = IconData(0xf492, fontFamily: _f); // rotateCw

  // Doctor actions (state machine)
  static const IconData next = IconData(0xf155, fontFamily: _f); // arrowRight
  static const IconData skip = IconData(0xf4d7, fontFamily: _f); // skipForward
  static const IconData recall = IconData(0xf491, fontFamily: _f); // rotateCcw
  static const IconData complete = IconData(0xf1ee, fontFamily: _f); // check

  // Patient status
  static const IconData position = IconData(0xf574, fontFamily: _f); // users
  static const IconData serving = IconData(0xf3c6, fontFamily: _f); // megaphone
  static const IconData bell = IconData(0xf19c, fontFamily: _f);
  static const IconData info = IconData(0xf36e, fontFamily: _f);

  // Misc
  static const IconData calendar = IconData(0xf1d2, fontFamily: _f);
  static const IconData addStaff = IconData(0xf56e, fontFamily: _f); // userPlus
  static const IconData save = IconData(0xf49d, fontFamily: _f);
  static const IconData clinic = IconData(0xf1cd, fontFamily: _f); // building2
  static const IconData chevron = IconData(0xf1fb, fontFamily: _f); // chevronRight
  static const IconData empty = IconData(0xf36a, fontFamily: _f); // inbox
  static const IconData offline = IconData(0xf236, fontFamily: _f); // cloudOff
}
