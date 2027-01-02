import 'services/language_packs.dart';
import 'services/symptom_guide.dart';

/// What the assistant says, in the language the user writes or chose.
class AssistantTexts {
  const AssistantTexts(this.language);
  final ReplyLanguage language;

  /// [key] is the name in [LanguagePack.texts]. English, Telugu, and Telugu in
  /// English letters are written out here.
  String _say(String key, String en, String te, String roman, [Map<String, Object> fill = const {}]) {
    var text = switch (language) {
      ReplyLanguage.english => en,
      ReplyLanguage.telugu => te,
      ReplyLanguage.romanTelugu => roman,
      _ => languagePacks[language]!.texts[key]!,
    };
    fill.forEach((k, v) => text = text.replaceAll('{$k}', '$v'));
    return text;
  }

  bool get _other => languagePacks.containsKey(language);

  String _kind(Specialty s) => language == ReplyLanguage.telugu ? s.te : s.en;

  /// Of the page. The app calls it Hospital Finder in English.
  String get page => language == ReplyLanguage.english ? 'Hospital Finder' : nearbyTitle;
  String callNumber(String n) => language == ReplyLanguage.english ? 'Call $n' : '$n · $call';
  String get stateNote => _say(
    'stateNote',
    "Picks the language of your state. Your location goes to your phone's address service to find the state.",
    'మీ రాష్ట్రం భాష ఎంచుకుంటుంది. రాష్ట్రం తెలుసుకోవడానికి మీ లొకేషన్ ఫోన్ అడ్రస్ సర్వీస్‌కి వెళ్తుంది.',
    'Mee rashtram bhasha enchukuntundi. Rashtram telusukovadaniki mee location phone address service ki velthundi.',
  );
  String get title => _say('title', 'What is wrong?', 'మీకు ఏమి బాధ ఉంది?', 'Meeku emi badha undi?');
  String get typeHere => _say('typeHere', 'Type here', 'ఇక్కడ టైప్ చేయండి', 'Ikkada type cheyandi');
  String get another => _say('another', 'Another problem', 'వేరే సమస్య', 'Vere samasya');
  String get searching => _say('searching', 'Searching…', 'వెతుకుతున్నాను…', 'Vethukutunnanu…');
  String get governmentWord => _say('government', 'Government', 'ప్రభుత్వ', 'Government');
  String get emergencyWord => _say('emergencyWord', 'Emergency', 'ఎమర్జెన్సీ', 'Emergency');
  String get emergencyTitle => _say('emergencyTitle', 'Emergency hospitals', 'ఎమర్జెన్సీ హాస్పిటల్స్', 'Emergency hospitals');
  String get noEmergency => _say(
    'noEmergency',
    'The map does not say which of these take emergencies. Call first and ask.',
    'వీటిలో ఎమర్జెన్సీ ఎక్కడ చూస్తారో మ్యాప్‌లో లేదు. ముందు కాల్ చేసి అడగండి.',
    'Veetilo emergency ekkada chustaro map lo ledu. Mundu call chesi adagandi.',
  );
  String get all => _say('all', 'All', 'అన్నీ', 'Anni');
  String get search => _say('search', 'Search hospitals', 'హాస్పిటల్ పేరు వెతకండి', 'Hospital peru vethakandi');
  String get similar => _say('similar', 'No exact match. Similar names:', 'ఇలాంటి పేర్లు:', 'Ilanti perlu:');
  String get none => _say('none', 'No hospital found', 'హాస్పిటల్ దొరకలేదు', 'Hospital dorakaledu');
  String get call => _say('call', 'Call', 'కాల్ చేయండి', 'Call cheyandi');
  String get map => _say('map', 'Show on map', 'మ్యాప్‌లో చూడండి', 'Map lo chudandi');

  String get help => _say('help', 'Tap a picture, or type below', 'కింద బొమ్మ నొక్కండి, లేదా టైప్ చేయండి', 'Kinda bomma nokkandi, leda type cheyandi');

  String get useLocation => _say('useLocation', 'Use my location', 'నా లొకేషన్ వాడు', 'Na location vadu');
  String get tryAgain => _say('tryAgain', 'Try again', 'మళ్లీ ప్రయత్నించు', 'Malli try cheyi');
  String get governmentTitle => _say('governmentTitle', 'Government hospitals', 'ప్రభుత్వ హాస్పిటల్స్', 'Government hospitals');
  String get matchingTitle => _say('matchingTitle', 'Hospitals for this problem', 'ఈ సమస్యకు హాస్పిటల్స్', 'Ee samasyaku hospitals');
  String get nearbyTitle => _say('nearbyTitle', 'Hospitals nearby', 'దగ్గరలోని హాస్పిటల్స్', 'Daggaraloni hospitals');
  String get othersTitle => _say('othersTitle', 'Other hospitals nearby', 'దగ్గరలోని ఇతర హాస్పిటల్స్', 'Daggaraloni vere hospitals');
  String showAll(int n, int km) => _say('showAll', 'Show all $n within $km km', '$km కి.మీ. లోపల అన్నీ చూపించు ($n)', '$km km lopala anni chupinchu ($n)', {'n': n, 'km': km});
  String get ratings => _say('ratings', 'See ratings in your map app', 'మ్యాప్‌లో రేటింగ్స్ చూడు', 'Map lo ratings chudu');
  String get note => _say(
    'note',
    'Distances are in a straight line. The list has no ratings and may be incomplete or out of date. Call before you go and ask if they treat this. This is not medical advice.',
    'దూరం నేరుగా కొలిచినది. ఈ జాబితాలో అన్నీ ఉండకపోవచ్చు, కొన్ని పాతవి కావచ్చు. వెళ్లే ముందు కాల్ చేసి, ఈ సమస్యకు చూస్తారా అని అడగండి. ఇది డాక్టర్ సలహా కాదు.',
    'Dooram neruga kolichinadi. Ee list lo anni undakapovachu, konni pathavi kavachu. Velle mundu call chesi, ee samasyaku chustara ani adagandi. Idi doctor salaha kaadu.',
  );

  String get didYouMean => _say(
    'didYouMean',
    'I did not fully understand that. Did you mean one of these?',
    'నాకు పూర్తిగా అర్థం కాలేదు. వీటిలో ఏదైనా చెప్పాలనుకున్నారా?',
    'Naku purthiga artham kaledu. Veetilo edaina cheppalanukunnara?',
  );

  String readAs(String text) => _say('readAs', 'I read this as "$text".', '"$text" అని అర్థం చేసుకున్నాను.', '"$text" ani artham chesukunnanu.', {'t': text});

  String get emergency => _say(
    'emergency',
    'This can be an emergency. Please call 112, or 108 for an ambulance, now. Do not wait for a search.',
    'ఇది అత్యవసర పరిస్థితి కావచ్చు. వెంటనే 112 కి, లేదా అంబులెన్స్ కోసం 108 కి కాల్ చేయండి. వెతకడం కోసం ఆగకండి.',
    'Idi emergency kavachu. Ventane 112 ki, leda ambulance kosam 108 ki call cheyandi. Search kosam aagakandi.',
  );

  String get askLocation => _say(
    'askLocation',
    'To find hospitals near you I need your location. Your approximate location goes to OpenStreetMap, and to your phone\'s address service for the area name. What you told me stays on this phone.',
    'దగ్గరలోని హాస్పిటల్స్ కోసం మీ లొకేషన్ కావాలి. మీ సుమారు లొకేషన్ OpenStreetMap కి, ఏరియా పేరు కోసం ఫోన్ అడ్రస్ సర్వీస్‌కి వెళ్తుంది. మీరు చెప్పిన సమస్య ఈ ఫోన్‌లోనే ఉంటుంది.',
    'Daggaralo hospitals kosam mee location kavali. Mee sumaru location OpenStreetMap ki, area peru kosam phone address service ki velthundi. Meeru cheppina samasya ee phone lone untundi.',
  );

  String get locationRefused => _say(
    'locationRefused',
    'I cannot search nearby without your location. You can allow it whenever you like.',
    'లొకేషన్ లేకుండా దగ్గరలో వెతకలేను. మీకు కావాలన్నప్పుడు అనుమతించవచ్చు.',
    'Location lekunda daggaralo vethakalenu. Meeku kavalannappudu allow cheyachu.',
  );

  String get locationOff => _say(
    'locationOff',
    'I could not find your location. Please check that location is on, and try again outside or near a window.',
    'మీ లొకేషన్ దొరకలేదు. ఫోన్‌లో లొకేషన్ ఆన్‌లో ఉందో చూసి, బయట లేదా కిటికీ దగ్గర మళ్లీ ప్రయత్నించండి.',
    'Mee location dorakaledu. Phone lo location on lo undo chusi, bayata leda kitiki daggara malli try cheyandi.',
  );

  String get noConnection => _say(
    'noConnection',
    'I could not load the hospitals. This needs the internet. Please check your connection and try again.',
    'హాస్పిటల్స్ లోడ్ కాలేదు. దీనికి ఇంటర్నెట్ కావాలి. కనెక్షన్ చూసి మళ్లీ ప్రయత్నించండి.',
    'Hospitals load kaledu. Deeniki internet kavali. Connection chusi malli try cheyandi.',
  );

  String get nothingFound => _say(
    'nothingFound',
    'The map shows no hospital within 20 km. It may be incomplete, so please also ask someone nearby.',
    '20 కి.మీ. లోపల మ్యాప్‌లో హాస్పిటల్ కనిపించలేదు. మ్యాప్‌లో అన్నీ ఉండకపోవచ్చు, దగ్గరలో ఎవరినైనా కూడా అడగండి.',
    '20 km lopala map lo hospital kanipinchaledu. Map lo anni undakapovachu, daggaralo evarinaina kuda adagandi.',
  );

  String get noGovernment => _say(
    'noGovernment',
    'The map shows no government hospital within 20 km. It may be incomplete, so please also ask someone nearby.',
    '20 కి.మీ. లోపల మ్యాప్‌లో ప్రభుత్వ హాస్పిటల్ కనిపించలేదు. మ్యాప్‌లో అన్నీ ఉండకపోవచ్చు, దగ్గరలో ఎవరినైనా కూడా అడగండి.',
    '20 km lopala map lo government hospital kanipinchaledu. Map lo anni undakapovachu, daggaralo evarinaina kuda adagandi.',
  );

  String get wider =>
      _say('wider', 'There was none within 5 km, so I looked up to 20 km.', '5 కి.మీ. లోపల ఏదీ లేదు, అందుకే 20 కి.మీ. వరకు వెతికాను.', '5 km lopala edi ledu, anduke 20 km varaku vethikanu.');

  String government(String? area) {
    if (_other) return area == null ? governmentTitle : '$governmentTitle: $area';
    final place = area ?? _say('', 'you', 'మీకు', 'meeku');
    return _say('', 'These government hospitals are near $place.', '$place దగ్గరలోని ప్రభుత్వ హాస్పిటల్స్ ఇవి.', '$place daggaralo unna government hospitals ivi.');
  }

  String found(Specialty? s, String? area, {required bool matching}) {
    if (_other) {
      return [
        area == null ? '$nearbyTitle.' : _say('found', '', '', '', {'p': area}),
        if (s != null && !matching) _say('noKind', '', '', ''),
      ].join(' ');
    }
    final place = area ?? _say('', 'you', 'మీకు', 'meeku');
    if (s == null) return _say('', 'These hospitals are near $place.', '$place దగ్గరలోని హాస్పిటల్స్ ఇవి.', '$place daggaralo unna hospitals ivi.');
    final kind = _kind(s);
    if (matching) {
      return _say(
        '',
        'A $kind doctor is a good choice for this. These are near $place.',
        'దీనికి $kind డాక్టర్‌ని చూపించుకోవడం మంచిది. $place దగ్గరలో ఇవి ఉన్నాయి.',
        'Deeniki $kind doctor ni chupinchukovadam manchidi. $place daggaralo ivi unnayi.',
      );
    }
    return _say(
      '',
      'A $kind doctor is a good choice for this. The map names no such hospital near $place, so please call these first and ask.',
      'దీనికి $kind డాక్టర్‌ని చూపించుకోవడం మంచిది. $place దగ్గరలో అలాంటి హాస్పిటల్ మ్యాప్‌లో లేదు, కాబట్టి వీటికి ముందు కాల్ చేసి అడగండి.',
      'Deeniki $kind doctor ni chupinchukovadam manchidi. $place daggaralo alanti hospital map lo ledu, kabatti veetiki mundu call chesi adagandi.',
    );
  }

  String savedOn(String date) => _say('savedOn', 'No connection, so this list is from $date.', 'కనెక్షన్ లేదు, ఇది $date నాటి జాబితా.', 'Connection ledu, idi $date nati list.', {'d': date});
}
