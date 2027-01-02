import 'language_packs.dart';
import 'similar.dart';

/// Kinds of care a hospital can offer. [_places] recognises them in the names
/// and tags of hospitals, [_direct] and [_parts] in what the user says.
enum Specialty {
  orthopedic(
    en: 'bone and joint',
    te: 'ఎముకలు, కీళ్ల',
    places: r'ortho|\bbones?\b|\bjoints?\b|spine|fracture|ఆర్థో|ఎముక',
    direct: r'\b(backache|arthritis|fractured?|sprain(ed)?|sciatica)\b|కీళ్ల నొప్పు|నడుము నొప్పి|ఎముక విరి',
    parts: r'\b(legs?|knees?|ankles?|foot|feet|hips?|joints?|bones?|shoulders?|elbows?|wrists?|hands?|arms?|back|neck|heels?|kaa?lu|kaa?llu|kaa?li|mokaa?li|mokaa?lu|mokaa?llu|cheti|vennu|venna|nadumu|nadum|bhujam|bujam|cheyyi|cheyi|chethulu|meda|keellu|killu|emuka|madama|paadam)\b|కాలు|కాళ్ల|కాలి|మోకా|నడుము|భుజం|చేయి|చెయ్యి|చేతులు|మెడ|కీళ్ల|ఎముక|మడమ|పాదం',
  ),
  heart(
    en: 'heart',
    te: 'గుండె',
    places: r'cardi|\bheart\b|గుండె',
    direct: r'\b(palpitations?|heart attack|gunde ?potu)\b|గుండెపోటు',
    parts: r'\b(chest|heart|gunde|gundelo|chaa?thi|chaa?ti)\b|గుండె|ఛాతీ|ఛాతి|చాతీ',
  ),
  eye(
    en: 'eye',
    te: 'కంటి',
    places: r'\beyes?\b|ophthal|netra|\bvision\b|retina|కంటి|నేత్ర',
    direct: r'\b(cataract|blurred vision|blurry vision)\b|చూపు మసక',
    parts: r'\b(eyes?|kannu|kallu|kanti|kallalo)\b|కన్ను|కళ్ల|కళ్లు|కంటి',
  ),
  dental(
    en: 'dental',
    te: 'దంత',
    places: r'dent(al|ist)|\b(teeth|tooth)\b|దంత',
    direct: r'\b(toothache|cavity)\b',
    parts: r'\b(tooth|teeth|gums?|pannu|pallu|panti|chigullu)\b|పన్ను|పళ్ల|పళ్లు|పంటి|చిగుళ్ల',
  ),
  ent(
    en: 'ear, nose and throat',
    te: 'చెవి, ముక్కు, గొంతు',
    places: r'\be\.?n\.?t\b|otolaryn|చెవి',
    direct: r'\b(earache|sinus|sinusitis|tonsils?|tonsillitis)\b',
    parts: r'\b(ears?|nose|throat|chevi|mukku|gonthu|gontu)\b|చెవి|ముక్కు|గొంతు',
  ),
  skin(en: 'skin', te: 'చర్మ', places: r'dermat|\bskin\b|చర్మ', direct: r'\b(rash(es)?|itching|eczema|acne|pimples?|durada|dhurada)\b|దురద|దద్దుర్లు|మొటిమ', parts: r'\b(skin|charmam)\b|చర్మం'),
  stomach(
    en: 'stomach and digestion',
    te: 'జీర్ణకోశ',
    places: r'gastro|digestive|\bliver\b|hepat|గ్యాస్ట్రో',
    direct: r'\b(stomachache|acidity|gastric|diarrh?o?ea|constipation|loose motions?|virechanalu|motions|ulcer)\b|విరేచనాలు|అజీర్తి|మోషన్స్',
    parts: r'\b(gas|gyas|stomach|abdomen|belly|tummy|kadupu|kadupulo|potta|pottalo)\b|కడుపు|పొట్ట|గ్యాస్',
  ),
  brain(
    en: 'brain and nerve',
    te: 'మెదడు, నరాల',
    places: r'neuro|\bbrain\b|న్యూరో',
    direct: r'\b(headache|migraine|seizures?|epilepsy|tala ?noppi|thala ?noppi)\b|తలనొప్పి|మూర్ఛ',
    parts: r'\b(head|tala|thala|nerves?|naraa?lu)\b|తల(లో)?(?![\u0C00-\u0C7F])|నరాలు',
  ),
  kidney(
    en: 'kidney and urinary',
    te: 'కిడ్నీ',
    places: r'nephro|urolog|kidney|dialysis|కిడ్నీ',
    direct: r'\b(kidney stones?|burning urination|urine infection)\b|కిడ్నీలో రా',
    parts: r'\b(kidneys?|urine|moothram|mutram)\b|కిడ్నీ|మూత్రం',
  ),
  lungs(
    en: 'lung and chest',
    te: 'ఊపిరితిత్తుల',
    places: r'pulmo|\blungs?\b|\bchest\b|respirat|ఛాతీ',
    direct: r'\b(asthma|wheezing|cough|daggu|dhaggu|ayasam|aayasam)\b|దగ్గు|ఆయాసం|ఉబ్బసం',
    parts: r'\blungs?\b|ఊపిరితిత్తు',
  ),
  children(
    en: "children's",
    te: 'పిల్లల',
    places: r'child|paediat|pediat|\bkids?\b|neonat|పిల్లల',
    direct: r'\b(pediatric(ian)?|paediatric(ian)?)\b|పిల్లల (డాక్టర్|ఆసుపత్రి|హాస్పిటల్)',
    parts: r'\b(baby|babu|paapa|papa|pillalu|pillalaki|child|children)\b|పాప|బాబు|పిల్లల',
  ),
  women(
    en: 'women and maternity',
    te: 'స్త్రీల, ప్రసూతి',
    places: r'matern|women|gyn|obstet|fertility|test tube|\bivf\b|mother (and|&) child|ప్రసూతి|మెటర్నిటీ',
    direct: r'\b(pregnan(t|cy)|periods? pain|delivery hospital|garbham|garbhini|purudu|delivery nopp?\w*)\b|పురుడు|గర్భం|గర్భిణి|నెలసరి',
    parts: null,
  ),
  general(
    en: 'general',
    te: 'జనరల్',
    places: null,
    direct: r'\b(fever|(have|got|bad|catching) (a )?cold|vomit(s|ing)?|weakness|dizz(y|iness)|jwaram|jvaram|jaram|jalubu|vanthulu|vantulu|neerasam|dengue|malaria|typhoid|diabet\w+|(sugar|bp) (undh?i|vundh?i|problem|vyadhi|ekkuva|patient)|kallu thirug\w*|kallu tirug\w*|(dog ?bite|kukka kari\w*|kukka kaatu))\b|జ్వరం|జలుబు|వాంతులు|నీరసం|డెంగ్యూ|మలేరియా|షుగర్|బీపీ|కళ్లు తిరుగు|కుక్క కరి',
    parts: null,
  );

  const Specialty({required this.en, required this.te, required this._places, required this._direct, required this._parts});

  final String en, te;
  final String? _places, _direct, _parts;

  static bool _has(String? pattern, String text) => pattern != null && RegExp(pattern, caseSensitive: false).hasMatch(text);

  /// What a hospital's own name and tags say about it. Often nothing.
  static Set<Specialty> ofPlace(String text) => {
    for (final s in values)
      if (_has(s._places, text)) s,
  };
}

enum ReplyLanguage {
  english('English'),
  hindi('हिन्दी'),
  telugu('తెలుగు'),
  tamil('தமிழ்'),
  kannada('ಕನ್ನಡ'),
  malayalam('മലയാളം'),
  marathi('मराठी'),
  bengali('বাংলা'),
  gujarati('ગુજરાતી'),
  punjabi('ਪੰਜਾਬੀ'),
  odia('ଓଡ଼ିଆ'),
  assamese('অসমীয়া'),
  urdu('اردو'),

  /// Telugu in English letters: only for answers, not to choose.
  romanTelugu('Telugu');

  const ReplyLanguage(this.label);

  /// Its own name for itself.
  final String label;

  static final choices = values.where((l) => l != romanTelugu).toList();

  bool get rightToLeft => this == urdu;
}

/// What the user asked for.
class HealthNeed {
  const HealthNeed({this.specialty, this.emergency = false, this.government = false});

  /// Null when any hospital will do.
  final Specialty? specialty;
  final bool emergency;

  /// Asked for government hospitals.
  final bool government;
}

/// Finds the right kind of hospital for a complaint, by words alone and without
/// the internet. It points to a kind of doctor and never names an illness.
abstract final class SymptomGuide {
  static final _pain = RegExp(
    r'\b(pains?|paining|pein|nop(?!e\b)\w*|hurts?|hurting|aches?|aching|sore|swelling|swollen|swell|injur(y|ed)|broken|burning|infection|bleeding|problem|noppi|nopi|noppiga|noppulu|badha|baadha|vapu|vaapu|manta|debba|dhebba|samasya|fever|jwaram)\b|నొప్పి|నొప్పు|బాధ|వాపు|మంట|దెబ్బ|సమస్య|జ్వరం|పెయిన్',
    caseSensitive: false,
  );
  static final _care = RegExp(
    r'\b(hospitals?|dawakhana|davakhana|clinics?|doctors?|nursing home|aa?supatri|aspatri|vaidyudu|daktar)\b|ఆసుపత్రి|ఆస్పత్రి|హాస్పిటల్|దవాఖానా|దవాఖాన|క్లినిక్|డాక్టర్|వైద్యు|\bhospital',
    caseSensitive: false,
  );

  static final _emergency = RegExp(
    r"\b(emergency|casualty|trauma|ambulance|atyavasara\w*|heart attack|stroke|unconscious|not breathing|can'?t breathe|cannot breathe|breathless(ness)?|difficulty (in )?breathing|trouble breathing|heavy bleeding|snake ?bite|poison(ed|ing)?|suicid\w*|paralysis|oopiri aada\w*|upiri aada\w*|spruha|paamu kaatu|pamu katu|paa?mu kari\w*|(oo?|u|vu)piri|rakth?am (karu|kaaru|pothu|potu)\w*|accident)\b|గుండెపోటు|పక్షవాతం|ఊపిరి ఆడ|స్పృహ|పాము కాటు|పాము కరి|ఊపిరి రా|రక్తం కారు|ప్రమాదం|విషం|ఎమర్జెన్సీ|అత్యవసర|అంబులెన్స్",
    caseSensitive: false,
  );

  static final _government = RegExp(r'\b(gov|govt|gover\w*ment|sarkari|sarkaru|prabhutv\w*|prabhuthv\w*)\b|ప్రభుత్వ|గవర్నమెంట్|గవర్నమెంటు|సర్కారు', caseSensitive: false);

  static final _hurt = RegExp(r'\b(injur(y|ed)|debbal?u?|(body|ollu|vallu|ontlo) (pains?|nop\w*))\b|దెబ్బ|ఒళ్లు నొప్పు|ఒళ్ళు నొప్పు', caseSensitive: false);

  /// Telugu puts "in" and "to" at the end of the word: "talalo", "kaaliki".
  static String _withStems(String text) => [
    text,
    for (final w in Similar.words(text))
      if (w.length >= 6 && RegExp('^[a-z]+(lo|loo|ki|ku|ni)\$').hasMatch(w)) w.replaceFirst(RegExp('(loo?|ki|ku|ni)\$'), ''),
  ].join(' ');

  /// First letter of each script, and the language it is taken for.
  static const _scripts = [
    (0x0600, 0x06FF, ReplyLanguage.urdu), (0x0900, 0x097F, ReplyLanguage.hindi), (0x0980, 0x09FF, ReplyLanguage.bengali), (0x0A00, 0x0A7F, ReplyLanguage.punjabi), //
    (0x0A80, 0x0AFF, ReplyLanguage.gujarati), (0x0B00, 0x0B7F, ReplyLanguage.odia), (0x0B80, 0x0BFF, ReplyLanguage.tamil), (0x0C00, 0x0C7F, ReplyLanguage.telugu), //
    (0x0C80, 0x0CFF, ReplyLanguage.kannada), (0x0D00, 0x0D7F, ReplyLanguage.malayalam),
  ];

  /// Null for English letters. Two languages share the letters of Hindi and of
  /// Bengali; there the chosen one decides.
  static ReplyLanguage? _scriptOf(String text, ReplyLanguage chosen) {
    for (final c in text.runes) {
      for (final (from, to, language) in _scripts) {
        if (c < from || c > to) continue;
        if (language == ReplyLanguage.hindi && chosen == ReplyLanguage.marathi || language == ReplyLanguage.bengali && chosen == ReplyLanguage.assamese) return chosen;
        return language;
      }
    }
    return null;
  }

  /// Hindi in English letters is understood everywhere.
  static Iterable<LanguagePack> _packs(String text, ReplyLanguage chosen) => {
    ?languagePacks[_scriptOf(text, chosen) ?? chosen],
    if (_scriptOf(text, chosen) == null) languagePacks[ReplyLanguage.hindi]!,
  };

  /// Dots below and letters that exist in two forms make no difference.
  static String _plain(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[\u093C\u09BC\u0A3C\u0B3C\u200C\u200D]'), '')
      .replaceAllMapped(RegExp('[\u0958-\u095F\u09DC-\u09DF\u0A33\u0A36\u0A59-\u0A5E\u0B5C\u0B5D]'), (m) => _base[m[0]] ?? m[0]!);
  static const _base = {
    '\u0958': 'क', '\u0959': 'ख', '\u095A': 'ग', '\u095B': 'ज', '\u095C': 'ड', '\u095D': 'ढ', '\u095E': 'फ', '\u095F': 'य', '\u09DC': 'ড', '\u09DD': 'ঢ', '\u09DF': 'য', //
    '\u0A33': 'ਲ', '\u0A36': 'ਸ', '\u0A59': 'ਖ', '\u0A5A': 'ਗ', '\u0A5B': 'ਜ', '\u0A5E': 'ਫ', '\u0B5C': 'ଡ', '\u0B5D': 'ଢ',
  };

  static final _latin = RegExp('^[a-z]');
  static final _cut = <String, List<String>>{};
  static List<String> _stems(String? words) => words == null ? const [] : _cut[words] ??= _plain(words).split(' ');

  /// "Subject", which begins like "poison" in many languages.
  static final _otherWords = RegExp('^(विषय|বিষয|ବିଷୟ|ವಿಷಯ|വിഷയ|વિષય)');
  static const _viramas = '\u094D\u09CD\u0A4D\u0ACD\u0B4D\u0BCD\u0C4D\u0CCD\u0D4D';

  /// Whether one of [stems] begins one of the [typed] words. English letters must
  /// sound the same. When [strict], a short beginning fits only a short word:
  /// "kaan" is an ear, but not in "Kaanpur hospital".
  static bool _in(List<String> typed, String? stems, {bool strict = false}) => _stems(stems).any(
    (s) => typed.any((t) {
      if (_latin.hasMatch(s)) return t == s || (t.length > 2 && s.length > 2 && Similar.sound(t) == Similar.sound(s));
      if (!t.startsWith(s) || _otherWords.hasMatch(t)) return false;
      if (s.length > 3 || t == s) return true;
      // Joined to the next letter it is another word: "dil" in "Dilli".
      return !_viramas.contains(t[s.length]) && (!strict || t.length <= s.length + 2);
    }),
  );

  static HealthNeed? _readPack(String text, LanguagePack pack) {
    final typed = Similar.words(_plain(text));
    final pain = _in(typed, pack.words['pain']), care = _in(typed, pack.words['care']);
    Specialty? find(Map<Specialty, String> words, {bool general = false, bool strict = false}) => [
      for (final e in words.entries)
        if ((e.key == Specialty.general) == general && _in(typed, e.value, strict: strict)) e.key,
    ].firstOrNull;
    final ill = find(pack.direct, general: true);
    final found = find(pack.direct) ?? (pain || care || ill != null ? find(pack.parts, strict: !pain && ill == null) : null) ?? ill;
    final emergency = _in(typed, pack.words['emer'], strict: true) || (found == Specialty.heart && !care);
    if (found == null && !care && !emergency) return null;
    return HealthNeed(specialty: found, emergency: emergency, government: care && _in(typed, pack.words['gov']));
  }

  /// Null when the text is not about health.
  static HealthNeed? read(String typed, [ReplyLanguage chosen = ReplyLanguage.english]) {
    var need = _readKnown(typed);
    for (final pack in _packs(typed, chosen)) {
      final more = _readPack(typed, pack);
      if (more == null) continue;
      need = HealthNeed(specialty: need?.specialty ?? more.specialty, emergency: (need?.emergency ?? false) || more.emergency, government: (need?.government ?? false) || more.government);
    }
    return need;
  }

  /// English and Telugu, which are also understood when mixed.
  static HealthNeed? _readKnown(String typed) {
    final text = _withStems(typed);
    final pain = _pain.hasMatch(text), care = _care.hasMatch(text);
    Specialty? found;
    for (final s in Specialty.values) {
      if (Specialty._has(s._direct, text)) {
        found = s;
        break;
      }
    }
    // A body part alone says nothing: "my leg day plan", "back in 5 minutes".
    if (found == null && (pain || care)) {
      for (final s in Specialty.values) {
        if (Specialty._has(s._parts, text) || (care && Specialty._has(s._places, text))) {
          found = s;
          break;
        }
      }
    }
    // Hurt, but nobody knows where.
    if (found == null && _hurt.hasMatch(text)) found = Specialty.general;
    final emergency = _emergency.hasMatch(text) || (found == Specialty.heart && pain);
    if (found == null && !care && !emergency) return null;
    return HealthNeed(specialty: found, emergency: emergency, government: care && _government.hasMatch(text));
  }

  /// Words worth recognising when misspelt, the most likely meant first.
  static final _words = Similar.words(
    'pain hospital leg chest knee head eye stomach back neck hand shoulder tooth ear throat heart fever cough headache '
    'government clinic doctor ankle joint elbow wrist heel foot bone fracture sprain arthritis backache teeth gums toothache nose sinus skin '
    'rash itching acne pimples abdomen belly tummy acidity gastric constipation diarrhoea vomiting brain nerve migraine seizures kidney kidneys urine '
    'lungs asthma wheezing baby child children pregnant pregnancy weakness dizziness swelling injury bleeding broken burning infection '
    'emergency ambulance casualty accident unconscious stroke paralysis poison suicide breathless snake bite heavy breathing difficulty trouble '
    'noppi noppiga kalu kallu mokalu nadumu bhujam cheyi chethulu meda keellu emuka madama paadam gunde chaathi kannu kanti pannu pallu panti '
    'chevi mukku gonthu charmam durada kadupu potta tala thala jwaram daggu jalubu vanthulu virechanalu neerasam ayasam aasupatri prabhutva garbham pillalu '
    'నొప్పి నొప్పిగా కాలు కాళ్లు మోకాలు నడుము మెడ భుజం చేయి గుండె ఛాతీ కన్ను కళ్లు పన్ను పళ్లు చెవి ముక్కు గొంతు చర్మం దురద కడుపు తలనొప్పి జ్వరం దగ్గు జలుబు '
    'వాంతులు విరేచనాలు నీరసం కిడ్నీ హాస్పిటల్ హాస్పిటల్స్ ఆసుపత్రి ప్రభుత్వ డాక్టర్',
  );

  /// Words as people say them, and the word that is meant.
  static const _spoken = {
    'aspatal': 'hospital', 'aspatri': 'hospital', 'aspathri': 'hospital', 'asupathri': 'hospital', 'haspatal': 'hospital', 'dawakana': 'hospital', 'davakana': 'hospital', //
    'stomak': 'stomach',
    'stamak': 'stomach',
    'istomach': 'stomach',
    'jaram': 'jwaram',
    'joram': 'jwaram',
    'fivar': 'fever',
    'hart': 'heart',
    'kaal': 'kalu',
    'kaf': 'cough',
    'koff': 'cough',
    'daktar': 'doctor',
    'dakter': 'doctor', //
    'aksident': 'accident',
    'emarjensi': 'emergency',
    'amarjensi': 'emergency',
    'ambulans': 'ambulance',
    'teet': 'teeth',
    'iyes': 'eye',
    'ise': 'eye',
    'sholdar': 'shoulder',
    'gavarnment': 'government',
    'gornment': 'government',
    'gorment': 'government',
    'sarkar': 'government', //
  };

  /// Everyday words that look like one of [_words] but are meant as they are.
  static final _everyday = {
    ...Similar.words(
      'naku naaku naa na nenu undhi undi ga lo ki ani daggara daggaralo chupinchu chupinchandi please near nearby me my i a the and for with is are was in on of to it have has had '
      'want need show find got paid pair paint plain plan part park hard heat heard hear here held hello help herd heap bank band bark pack pick black book feed feel feet fees feelings '
      'next nice note notes need neat nuts nosy test text chess cheat check cheap crest coach couch touch thought through there tell tall tale talk table tool total earn early year years easy every even ever '
      'stock strike store story skip spin sink king kind kids kite live life list line lend lent left let led legal lunch lung money month morning monday birth birthday bites bit bill hotel house hours hand hands handle '
      'hill hall heel heels cold could cough cloud food fool foot for form from fewer forever brain brown train body bond bone done gone joint join point print paper potato palm call calls calm kill kilo come coming '
      'work world word water weight walk walking walks loan loans expense expenses save savings rupees today tomorrow reminder medicine budget head heads ready read bread bed bad bag back black',
    ),
  };

  static final _phrases = [
    'leg pain', 'knee pain', 'back pain', 'neck pain', 'hand pain', 'shoulder pain', 'chest pain', 'headache', 'eye pain', 'tooth pain', 'ear pain', 'throat pain', 'stomach pain', //
    'fever', 'cough', 'skin itching', 'kidney pain', 'pregnancy', 'emergency hospital', 'government hospital', "children's hospital", 'hospitals near me', //
    'kalu noppi', 'mokalu noppi', 'nadumu noppi', 'meda noppi', 'bhujam noppi', 'gunde noppi', 'tala noppi', 'kanti noppi', 'panti noppi', 'chevi noppi', 'gonthu noppi', 'kadupu noppi', //
    'jwaram', 'daggu', 'durada', //
    'కాలు నొప్పి', 'మోకాలి నొప్పి', 'నడుము నొప్పి', 'మెడ నొప్పి', 'గుండె నొప్పి', 'తలనొప్పి', 'కంటి నొప్పి', 'పంటి నొప్పి', 'చెవి నొప్పి', 'గొంతు నొప్పి', 'కడుపు నొప్పి', //
    'జ్వరం', 'దగ్గు', 'దురద', 'ఎమర్జెన్సీ హాస్పిటల్', 'ప్రభుత్వ ఆసుపత్రి', 'దగ్గరలోని హాస్పిటల్స్',
  ];

  /// Every phrase that can be suggested, for tests.
  static List<String> get phrases => List.unmodifiable(_phrases);

  static List<String> examples(String text, [ReplyLanguage chosen = ReplyLanguage.english]) => switch (languageOf(text, chosen)) {
    ReplyLanguage.telugu => const ['కాలు నొప్పి', 'తలనొప్పి', 'జ్వరం', 'ప్రభుత్వ ఆసుపత్రి'],
    ReplyLanguage.romanTelugu => const ['kalu noppi', 'tala noppi', 'jwaram', 'government hospital'],
    ReplyLanguage.english => const ['leg pain', 'headache', 'fever', 'government hospital'],
    final l => [
      for (final i in const [7, 4, 3, 1]) languagePacks[l]!.problems[i],
    ],
  };

  /// [text] with misspelt health words put right.
  static String correct(String text, [ReplyLanguage chosen = ReplyLanguage.english]) => text.replaceAllMapped(Similar.word, (m) {
    final typed = m[0]!.toLowerCase();
    if (_everyday.contains(typed) || _words.contains(typed) || read(typed, chosen) != null || _pain.hasMatch(typed)) return m[0]!;
    final pack = languagePacks[_scriptOf(typed, chosen) ?? chosen];
    final plain = _plain(typed);
    if (pack != null && [...pack.words.values, ...pack.parts.values].any((w) => _in([plain], w))) return m[0]!;
    if (_spoken[typed.replaceAllMapped(RegExp(r'(.)\1{2,}'), (m) => m[1]! * 2)] case final meant?) return meant;
    String? best;
    var least = 99;
    void look(String w, String meant) {
      if (!Similar.close(typed, w)) return;
      final d = Similar.distance(typed, w);
      if (d < least) (best, least) = (meant, d);
    }

    for (final w in _words) {
      look(w, w);
    }
    if (pack != null) {
      for (final w in [
        ...Similar.words(pack.problems.join(' ')),
        for (final v in [...pack.words.values, ...pack.parts.values, ...pack.direct.values]) ...v.split(' '),
      ]) {
        if (w.length > 3) look(w, w);
      }
    }
    _spoken.forEach(look);
    // Typed without the space: "legpain".
    return best ?? _phrases.where((p) => p.contains(' ') && Similar.close(typed, p.replaceAll(' ', ''))).firstOrNull ?? m[0]!;
  });

  /// What the user needs, also when words are misspelt. The text comes along when
  /// it had to be corrected, so that the user can see how it was read.
  static (HealthNeed?, String?) understand(String text, [ReplyLanguage chosen = ReplyLanguage.english]) {
    final need = read(text, chosen), fixed = correct(text, chosen);
    if (fixed == text) return (need, null);
    final other = read(fixed, chosen);
    final better =
        other != null &&
        (need == null ||
            ((need.specialty == null || need.specialty == other.specialty) &&
                ((need.specialty == null && other.specialty != null) || (!need.government && other.government) || (!need.emergency && other.emergency))));
    return better ? (other, fixed) : (need, null);
  }

  /// Complaints like the one typed so far, the most similar first.
  static List<String> similar(String text, int count, [ReplyLanguage chosen = ReplyLanguage.english]) {
    final script = _scriptOf(text, chosen), pack = languagePacks[script ?? chosen];
    final own = pack == null ? const <String>[] : _ownSimilar(text, pack);
    if (own.length >= count || script != null && pack != null) return own.take(count).toList();
    return {...own, ..._knownSimilar(text, count, onlyEnglish: pack != null)}.take(count).toList();
  }

  /// The picture that stands for each kind of care.
  static const _picture = {
    Specialty.orthopedic: 7, Specialty.heart: 5, Specialty.brain: 4, Specialty.stomach: 6, Specialty.eye: 10, Specialty.dental: 11, Specialty.ent: 12, //
    Specialty.kidney: 15, Specialty.general: 3, Specialty.lungs: 13, Specialty.skin: 16, Specialty.women: 17, Specialty.children: 18,
  };

  static List<String> _ownSimilar(String text, LanguagePack pack) {
    final typed = Similar.words(_plain(text)).where((w) => w.length > 1 && !_everyday.contains(w)).toList();
    bool like(String t, String w) => w.startsWith(t) || Similar.close(t, w) || (w.length > 3 && t.startsWith(w));
    bool any(String words) => _stems(words).any((w) => typed.any((t) => like(t, w)));
    return {
      for (final words in [pack.parts, pack.direct])
        for (final e in words.entries)
          if (any(e.value)) pack.problems[_picture[e.key]!],
      for (final p in pack.problems)
        if (any(p)) p,
    }.toList();
  }

  static List<String> _knownSimilar(String text, int count, {required bool onlyEnglish}) {
    final typed = [
      for (final w in Similar.words(text))
        if (w.length > 1 && (!_everyday.contains(w) || _words.contains(w))) w,
    ];
    if (typed.isEmpty) return const [];
    int score(String phrase) {
      var sum = 0;
      final words = Similar.words(phrase);
      for (final t in typed) {
        var most = 0;
        for (final w in words) {
          final start = w.length > t.length ? w.substring(0, t.length) : w;
          final s = w == t ? 5 : (w.startsWith(t) ? 4 : (Similar.close(t, w) ? 3 : (t.length >= 3 && t[0] == w[0] && Similar.distance(t, start) <= 1 ? 2 : 0)));
          // Nearly every phrase has the word for pain, so the body part decides.
          final weight = _pain.hasMatch(w) ? 1 : 2;
          if (s * weight > most) most = s * weight;
        }
        sum += most;
      }
      return sum;
    }

    final found = [
      for (final (i, p) in (onlyEnglish ? _phrases.take(21) : _phrases).indexed)
        if (score(p) case final s when s > 0) (p, s, i),
    ]..sort((a, b) => a.$2 == b.$2 ? a.$3 - b.$3 : b.$2 - a.$2);
    return [for (final f in found.take(count)) f.$1];
  }

  static final _roman = RegExp(
    r'\b(naa?ku|naa?|nenu|undhi|undi|unnay\w*|vundi|ga|noppi|nopi|kaa?vaa?li|chupinchu\w*|chupin\w*|choopinchu\w*|cheppu\w*|cheppandi|daggara\w*|dhaggara\w*|ekkada|ela|enti|emiti|jwaram|daggu|aa?supatri|namaskaram|baa?gunnara)\b',
    caseSensitive: false,
  );

  /// Answers in the way the user writes.
  static ReplyLanguage languageOf(String text, [ReplyLanguage chosen = ReplyLanguage.english]) {
    final script = _scriptOf(text, chosen);
    if (script != null) return script;
    if ((chosen == ReplyLanguage.telugu || chosen == ReplyLanguage.english) && _roman.hasMatch(text)) return ReplyLanguage.romanTelugu;
    return chosen;
  }
}
