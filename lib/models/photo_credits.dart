/// Yapboz fotoğraflarının sahipleri. Lisans gereği uygulamada gösterilir.
class PhotoCredit {
  const PhotoCredit(
    this.place,
    this.author,
    this.license,
    this.licenseUrl,
    this.source,
  );

  final String place;
  final String author;
  final String license;
  final String licenseUrl;
  final String source;
}

const List<PhotoCredit> photoCredits = [
  PhotoCredit(
    'Kapadokya',
    'Bernard Gagnon',
    'CC BY-SA 3.0',
    'https://creativecommons.org/licenses/by-sa/3.0/',
    'https://commons.wikimedia.org/wiki/File:Hot_air_balloon_in_Cappadocia_02.jpg',
  ),
  PhotoCredit(
    'Santorini',
    'Giles Laurent',
    'CC BY-SA 4.0',
    'https://creativecommons.org/licenses/by-sa/4.0/',
    'https://commons.wikimedia.org/wiki/File:1000_Three_domes_of_Oia_in_Santorini_Photo_by_Giles_Laurent.jpg',
  ),
  PhotoCredit(
    'Venedik',
    'Wolfgang Moroder',
    'CC BY-SA 3.0',
    'https://creativecommons.org/licenses/by-sa/3.0/',
    'https://commons.wikimedia.org/wiki/File:Canal_Grande_Chiesa_della_Salute_e_Dogana_dal_ponte_dell_Accademia.jpg',
  ),
  PhotoCredit(
    'Paris',
    'Jorge Royan',
    'CC BY-SA 3.0',
    'https://creativecommons.org/licenses/by-sa/3.0/',
    'https://commons.wikimedia.org/wiki/File:Paris_-_The_Eiffel_Tower_in_spring_-_2307.jpg',
  ),
  PhotoCredit(
    'İsviçre Alpleri',
    'Roy Egloff',
    'CC BY-SA 4.0',
    'https://creativecommons.org/licenses/by-sa/4.0/',
    'https://commons.wikimedia.org/wiki/File:CH.VS.Zermatt_Sunnegga_Grindjisee_Matterhorn_9034_16x9-R_16K.jpg',
  ),
  PhotoCredit(
    'İstanbul',
    'Till Niermann',
    'CC BY 3.0',
    'https://creativecommons.org/licenses/by/3.0/',
    'https://commons.wikimedia.org/wiki/File:New_Mosque,_Istanbul,_from_Bosphorus.jpg',
  ),
  PhotoCredit(
    'Roma',
    'Diliff',
    'CC BY-SA 2.5',
    'https://creativecommons.org/licenses/by-sa/2.5/',
    'https://commons.wikimedia.org/wiki/File:Colosseum_in_Rome,_Italy_-_April_2007.jpg',
  ),
  PhotoCredit(
    'Londra',
    'Diego Delso',
    'CC BY-SA 4.0',
    'https://creativecommons.org/licenses/by-sa/4.0/',
    'https://commons.wikimedia.org/wiki/File:Puente_de_la_Torre,_Londres,_Inglaterra,_2014-08-11,_DD_092.JPG',
  ),
  PhotoCredit(
    'Fuji Dağı',
    'Jordy Meow',
    'CC BY 3.0',
    'https://creativecommons.org/licenses/by/3.0/',
    'https://commons.wikimedia.org/wiki/File:Yamanakako_Lake.jpg',
  ),
  PhotoCredit(
    'Prag',
    'DXR',
    'CC BY-SA 4.0',
    'https://creativecommons.org/licenses/by-sa/4.0/',
    'https://commons.wikimedia.org/wiki/File:North_view_of_Charles_Bridge_from_M%C3%A1nes%C5%AFv_most,_Prague_20160808_1.jpg',
  ),
  PhotoCredit(
    'New York',
    'Jakub Hałun',
    'CC BY 4.0',
    'https://creativecommons.org/licenses/by/4.0/',
    'https://commons.wikimedia.org/wiki/File:Manhattan_skyline_from_Upper_New_York_Bay,_20231001_1041_0889.jpg',
  ),
  PhotoCredit(
    'Pamukkale',
    'Bernard Gagnon',
    'CC BY-SA 3.0',
    'https://creativecommons.org/licenses/by-sa/3.0/',
    'https://commons.wikimedia.org/wiki/File:Pamukkale_01.jpg',
  ),
  PhotoCredit(
    'Machu Picchu',
    'Diego Delso',
    'CC BY-SA 4.0',
    'https://creativecommons.org/licenses/by-sa/4.0/',
    'https://commons.wikimedia.org/wiki/File:Machu_Picchu,_Per%C3%BA,_2015-07-30,_DD_47.JPG',
  ),
  PhotoCredit(
    'Norveç Fiyordu',
    'Ximonic (Simo Räsänen)',
    'CC BY-SA 3.0',
    'https://creativecommons.org/licenses/by-sa/3.0/',
    'https://commons.wikimedia.org/wiki/File:Geirangerfjord_from_%C3%98rnesvingen,_2013_June.jpg',
  ),
  PhotoCredit(
    'Dubai',
    'Timothy A. Gonsalves',
    'CC BY-SA 4.0',
    'https://creativecommons.org/licenses/by-sa/4.0/',
    'https://commons.wikimedia.org/wiki/File:Jaddaf_Skyline_View_Dubai_Jul23_A7C_05226.jpg',
  ),
];
