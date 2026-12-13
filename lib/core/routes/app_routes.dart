class AppRoutes {
  AppRoutes._();

  static const String authentication = '/auth';
  static const String wardrobe = '/wardrobe';
  static const String outfit = '/outfit';
  static const String calendar = '/calendar';
  static const String colorLab = '/color-lab';

  static const List<String> mainScreens = [
    wardrobe,
    outfit,
    calendar,
    colorLab,
  ];
}
