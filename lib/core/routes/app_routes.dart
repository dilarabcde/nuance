class AppRoutes {
  AppRoutes._();

  // Ekran yollarını tek yerde tutuyorum ki isimleri gerektiğinde kolayca değiştireyim.
  static const String authentication = '/auth';
  static const String wardrobe = '/wardrobe';
  static const String outfit = '/outfit';
  static const String calendar = '/calendar';
  static const String colorLab = '/color-lab';

  // Projede alt menüde yer alan dört ana ekranın yolu.
  static const List<String> mainScreens = [
    wardrobe,
    outfit,
    calendar,
    colorLab,
  ];
}
