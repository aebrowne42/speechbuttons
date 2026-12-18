import 'package:flutter/foundation.dart';

/// Where a bundled photo came from, and the licence it is used under.
@immutable
class PhotoCredit {
  const PhotoCredit({
    required this.asset,
    required this.title,
    required this.author,
    required this.license,
    required this.source,
  });

  /// Asset path, as used by `IconEntry.photo`.
  final String asset;
  final String title;
  final String author;
  final String license;

  /// The file's page on Wikimedia Commons.
  final String source;
}

/// Credits for the photos in `assets/food/`, shown on the app's licences
/// page (Settings > About). Every photo an `IconEntry` uses must be listed
/// here; a test checks this.
abstract final class PhotoCredits {
  static const List<PhotoCredit> all = [
    PhotoCredit(
      asset: "assets/food/water.jpg",
      title: "202408261703 IMG 2954.jpg",
      author: "ウィ貴公子",
      license: "CC BY-SA 4.0",
      source:
          "https://commons.wikimedia.org/wiki/File:202408261703_IMG_2954.jpg",
    ),
    PhotoCredit(
      asset: "assets/food/milk.jpg",
      title: "Buttermilk-(right)-and-Milk-(left).jpg",
      author: "Ukko-wc",
      license: "CC BY-SA 3.0",
      source: "https://commons.wikimedia.org/wiki/File:Buttermilk-(right)-and-Milk-(left).jpg",
    ),
    PhotoCredit(
      asset: "assets/food/juice.jpg",
      title: "2021-10-10 08 12 00 A glass of orange juice at the Denny's in Kailua-Kona, Hawaii County, Hawaii.jpg",
      author: "Famartin",
      license: "CC BY-SA 4.0",
      source: "https://commons.wikimedia.org/wiki/File:2021-10-10_08_12_00_A_glass_of_orange_juice_at_the_Denny%27s_in_Kailua-Kona,_Hawaii_County,_Hawaii.jpg",
    ),
    PhotoCredit(
      asset: "assets/food/apple.jpg",
      title: "Apple-003.jpg",
      author: "Amada44",
      license: "Public domain",
      source: "https://commons.wikimedia.org/wiki/File:Apple-003.jpg",
    ),
    PhotoCredit(
      asset: "assets/food/banana.jpg",
      title: "Bananas (white background).jpg",
      author: "Justus Blümer from Deutschland",
      license: "CC BY 2.0",
      source: "https://commons.wikimedia.org/wiki/File:Bananas_(white_background).jpg",
    ),
    PhotoCredit(
      asset: "assets/food/bread.jpg",
      title: "Breads of Moskovskaya Oblast. img 009.jpg",
      author: "Dmitry Makeev",
      license: "CC BY-SA 4.0",
      source: "https://commons.wikimedia.org/wiki/File:Breads_of_Moskovskaya_Oblast._img_009.jpg",
    ),
    PhotoCredit(
      asset: "assets/food/snack.jpg",
      title: "Arnott's Jatz crackers.jpg",
      author: "Mx. Granger",
      license: "CC0",
      source: "https://commons.wikimedia.org/wiki/File:Arnott%27s_Jatz_crackers.jpg",
    ),
    PhotoCredit(
      asset: "assets/food/cookie.jpg",
      title: "109 365 - Double Choc Chip Cookies (6343791094).jpg",
      author: "Kelly Hunter from Gold Coast, Australia",
      license: "CC BY 2.0",
      source: "https://commons.wikimedia.org/wiki/File:109_365_-_Double_Choc_Chip_Cookies_(6343791094).jpg",
    ),
    PhotoCredit(
      asset: "assets/food/ice_cream.jpg",
      title: "Almaty, Kazakhstan (Алматы, Қазақстан) 2026 ice cream - 2.jpg",
      author: "Sharon Hahn Darlin",
      license: "CC BY 4.0",
      source: "https://commons.wikimedia.org/wiki/File:Almaty,_Kazakhstan_(%D0%90%D0%BB%D0%BC%D0%B0%D1%82%D1%8B,_%D2%9A%D0%B0%D0%B7%D0%B0%D2%9B%D1%81%D1%82%D0%B0%D0%BD)_2026_ice_cream_-_2.jpg",
    ),
    PhotoCredit(
      asset: "assets/food/pizza.jpg",
      title: "Cooked frozen pizza.jpg",
      author: "Dr Salvus",
      license: "CC BY-SA 4.0",
      source: "https://commons.wikimedia.org/wiki/File:Cooked_frozen_pizza.jpg",
    ),
    PhotoCredit(
      asset: "assets/food/breakfast.jpg",
      title: "Bowl of mixed cereals.jpg",
      author: "Toby Scratch Fanatic",
      license: "CC0",
      source:
          "https://commons.wikimedia.org/wiki/File:Bowl_of_mixed_cereals.jpg",
    ),
    PhotoCredit(
      asset: "assets/food/lunch.jpg",
      title: "8481 boulevard Newman - 17.jpg",
      author: "Jeangagnon",
      license: "CC BY-SA 4.0",
      source: "https://commons.wikimedia.org/wiki/File:8481_boulevard_Newman_-_17.jpg",
    ),
    PhotoCredit(
      asset: "assets/food/dinner.jpg",
      title: "La Pasta - Uberaba (7794981522).jpg",
      author: "Carlos Lopes from Uberaba-MG, Brasil",
      license: "CC BY-SA 2.0",
      source: "https://commons.wikimedia.org/wiki/File:La_Pasta_-_Uberaba_(7794981522).jpg",
    ),
  ];

  static PhotoCredit? forAsset(String asset) {
    for (final c in all) {
      if (c.asset == asset) return c;
    }
    return null;
  }

  static String get licenseText => [
    'Food button photos are from Wikimedia Commons, used under the '
        'licences listed below (CC BY and CC BY-SA are Creative Commons '
        'Attribution and Attribution-ShareAlike, see '
        'https://creativecommons.org/licenses/). The photos were cropped '
        'and resized; each edited photo is shared under the same licence '
        'as its original.',
    for (final c in all)
      '${c.title}\nBy ${c.author}. ${c.license}.\n${c.source}',
  ].join('\n\n');

  /// Adds the credits to the licences page shown by `showLicensePage`.
  static void register() {
    LicenseRegistry.addLicense(
      () => Stream.value(
        LicenseEntryWithLineBreaks(['Food photos'], licenseText),
      ),
    );
  }
}
