import 'package:responsive_framework/responsive_framework.dart';

class AppBreakpoints {
  static const double mobile = 600;
  static const double tablet = 1024;
  static const double laptop = 1440;
  static const double desktop = double.infinity;
  static const ranges = [
    Breakpoint(start: 0, end: mobile, name: MOBILE),
    Breakpoint(start: mobile + 1, end: tablet, name: TABLET),
    Breakpoint(start: tablet + 1, end: laptop, name: 'LAPTOP'),
    Breakpoint(start: laptop + 1, end: desktop, name: DESKTOP),
  ];
}
