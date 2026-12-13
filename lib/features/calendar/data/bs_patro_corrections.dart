import 'dart:math' as math;

/// Curated correction entry replacing a corrupted or missing day in the upstream patro tables.
final class BsPatroOverride {
  const BsPatroOverride({
    required this.isHoliday,
    required this.eventsNp,
    required this.eventsEn,
  });

  final bool isHoliday;
  final List<String> eventsNp;
  final List<String> eventsEn;
}

/// Verified corrections and BS 2084 festival/holiday data for [BsPatro].
///
/// Upstream `nepdate_patro` carries stale 2082 entries into 2083–2084 (such as marking
/// Mangsir 18, 2083 as Udhauli), leaves gaps during Dashain and Tihar 2083, omits Islamic
/// and Kathmandu Valley holidays, and lacks tithi/holiday data for BS 2084.
abstract final class BsPatroCorrections {
  static const Map<int, BsPatroOverride> _overrides = {
    // ── BS 2082 fixes ────────────────────────────────────────────────────────────────────────────
    20820617: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['दशैं बिदा', 'पापांकुशा एकादशी व्रत', 'विश्व मुस्कान दिवस'],
      eventsEn: ['Dashain Holiday', 'Papankusha Ekadashi Brata', 'World Smile Day'],
    ),

    // ── BS 2083 fixes ────────────────────────────────────────────────────────────────────────────
    20830214: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['बक्र ईद (उल-अजहा)', 'प्रदोष व्रत'],
      eventsEn: ['Bakra Eid (Eid ul-Adha)', 'Pradosh Brata'],
    ),
    20830306: BsPatroOverride(
      isHoliday: true,
      eventsNp: [
        'भोटो जात्रा (काठमाडौँ उपत्यका बिदा)',
        'सिथि नख:',
        'कुमारषष्ठी',
        'विश्व शरणार्थी दिवस',
      ],
      eventsEn: [
        'Bhoto Jatra (Valley Holiday)',
        'Sithi Nakha',
        'Kumar Shashthi',
        'World Refugee Day',
      ],
    ),
    20830702: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['दशैं बिदा (महाअष्टमी)'],
      eventsEn: ['Dashain Holiday'],
    ),
    20830706: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['दशैं बिदा', 'प्रदोष व्रत'],
      eventsEn: ['Dashain Holiday', 'Pradosh Brata'],
    ),
    20830719: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['रमा एकादशी व्रत'],
      eventsEn: ['Rama Ekadashi Brata'],
    ),
    20830723: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['गाई पूजा (तिहार बिदा)', 'तिहार बिदा', 'विश्व स्वतन्त्रता दिवस'],
      eventsEn: ['Gai Puja (Tihar Holiday)', 'Tihar Holiday', 'World Freedom Day'],
    ),
    20830726: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['तिहार बिदा', 'विश्व निमोनिया दिवस'],
      eventsEn: ['Tihar Holiday', 'World Pneumonia Day'],
    ),
    20830816: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['अन्तर्राष्ट्रिय दासता उन्मूलन दिवस'],
      eventsEn: ['International Day for the Abolition of Slavery'],
    ),
    20830818: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['उत्पतिका एकादशी व्रत'],
      eventsEn: ['Utpattika Ekadashi Brata'],
    ),
    20830909: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['उधौली पर्व', 'य:मरि पुन्हि', 'धान्यपूर्णिमा', 'ज्यापु दिवस'],
      eventsEn: ['Udhauli Festival', 'Yomari Punhi', 'Dhanya Purnima', 'Jyapu Day'],
    ),
    20831126: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['ईद उल फितर'],
      eventsEn: ['Eid ul-Fitr'],
    ),

    // ── BS 2084 holidays & major festivals (aligned with NepaliDateTime / BsMonthData) ──────────
    20840101: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['नयाँ वर्ष २०८४', 'चैते दशैँ', 'मेष संक्रान्ति', 'बिस्का: जात्रा'],
      eventsEn: ['New Year 2084', 'Chaite Dashain', 'Mesh Sankranti', 'Bisket Jatra'],
    ),
    20840102: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['रामनवमी व्रत', 'विश्व कला दिवस'],
      eventsEn: ['Ram Navami Brata', 'World Art Day'],
    ),
    20840105: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['विश्व सम्पदा दिवस'],
      eventsEn: ['World Heritage Day'],
    ),
    20840108: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['हनुमान जयन्ती', 'पूर्णिमा व्रत', 'छन्द दिवस'],
      eventsEn: ['Hanuman Jayanti', 'Purnima Brata', 'Chhanda Day'],
    ),
    20840111: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['लोकतन्त्र दिवस'],
      eventsEn: ['Democracy Day (Loktantra Diwas)'],
    ),
    20840118: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['अन्तर्राष्ट्रिय श्रमिक दिवस'],
      eventsEn: ['International Labour Day'],
    ),
    20840123: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['मातातीर्थ औंसी (आमाको मुख हेर्ने दिन)'],
      eventsEn: ["Mother's Day (Matatirtha Aunsi)"],
    ),
    20840126: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['अक्षय तृतीया'],
      eventsEn: ['Akshaya Tritiya'],
    ),
    20840201: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['वृष संक्रान्ति', 'अन्तर्राष्ट्रिय परिवार दिवस'],
      eventsEn: ['Vrisha Sankranti', 'International Day of Families'],
    ),
    20840203: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['बक्र ईद (उल-अजहा)'],
      eventsEn: ['Bakra Eid (Eid ul-Adha)'],
    ),
    20840206: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['बुद्ध जयन्ती', 'उभौली पर्व', 'चण्डी पूर्णिमा'],
      eventsEn: ['Buddha Jayanti', 'Ubhauli Festival', 'Chandi Purnima'],
    ),
    20840215: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['गणतन्त्र दिवस', 'सगरमाथा दिवस'],
      eventsEn: ['Republic Day', 'Sagarmatha Day'],
    ),
    20840222: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['विश्व वातावरण दिवस'],
      eventsEn: ['World Environment Day'],
    ),
    20840227: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['सिथि नख:'],
      eventsEn: ['Sithi Nakha'],
    ),
    20840301: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['मिथुन संक्रान्ति'],
      eventsEn: ['Mithuna Sankranti'],
    ),
    20840315: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['राष्ट्रिय धान दिवस', 'दहीचिउरा खाने दिन'],
      eventsEn: ['National Rice Day', 'Dahi Chiura Eating Day'],
    ),
    20840329: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['भानु जयन्ती'],
      eventsEn: ['Bhanu Jayanti'],
    ),
    20840401: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['साउने सङ्क्रान्ति', 'लुतो फाल्ने दिन'],
      eventsEn: ['Saune Sankranti', 'Luto Falne Din'],
    ),
    20840402: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['गुरु पुर्णिमा व्रत', 'व्यास जयन्ती'],
      eventsEn: ['Guru Purnima Brata', 'Vyas Jayanti'],
    ),
    20840415: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['खीर खाने दिन'],
      eventsEn: ['Kheer Khane Din'],
    ),
    20840422: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['नागपञ्चमी'],
      eventsEn: ['Nag Panchami'],
    ),
    20840432: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['जनै पूर्णिमा', 'रक्षा बन्धन', 'क्वाति खाने दिन', 'ऋषितर्पणी', 'संस्कृत दिवस'],
      eventsEn: ['Janai Purnima', 'Raksha Bandhan', 'Kwati Eating Day', 'Rishitarpani', 'Sanskrit Day'],
    ),
    20840501: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['गाईजात्रा (काठमाडौँ उपत्यका बिदा)', 'सिंह संक्रान्ति'],
      eventsEn: ['Gaijatra (Kathmandu Valley Holiday)', 'Simha Sankranti'],
    ),
    20840508: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['श्रीकृष्ण जन्माष्टमी'],
      eventsEn: ['Shree Krishna Janmashtami'],
    ),
    20840514: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['कुशे औंसी', 'बुबाको मुख हेर्ने दिन', 'मोतीराम भट्ट जन्मजयन्ती'],
      eventsEn: ['Kushe Aunsi', "Father's Day (Kushe Aunsi)", 'Motiram Bhatta Jayanti'],
    ),
    20840515: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['गौरा पर्व (सम्बन्धित समुदायलाई मात्र)'],
      eventsEn: ['Gaura Festival (Community Only)'],
    ),
    20840516: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['दर खाने दिन'],
      eventsEn: ['Daar Khane Din'],
    ),
    20840517: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['हरितालिका तीज (महिला कर्मचारीहरूलाई मात्र)'],
      eventsEn: ['Haritalika Teej (Women Employees Only)'],
    ),
    20840518: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['गणेश चतुर्थी'],
      eventsEn: ['Ganesh Chaturthi'],
    ),
    20840519: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['ऋषिपञ्चमी व्रत'],
      eventsEn: ['Rishi Panchami Brata'],
    ),
    20840522: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['निजामती सेवा दिवस'],
      eventsEn: ['Civil Service Day'],
    ),
    20840528: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['इन्द्रजात्रा (काठमाडौँ उपत्यका बिदा)', 'अनन्त चतुर्दशी व्रत'],
      eventsEn: ['Indra Jatra (Kathmandu Valley Holiday)', 'Ananta Chaturdashi Brata'],
    ),
    20840529: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['राष्ट्रिय बाल दिवस'],
      eventsEn: ["National Children's Day"],
    ),
    20840601: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['कन्या संक्रान्ति', 'विश्वकर्मा पूजा', 'राष्ट्रिय विज्ञान दिवस'],
      eventsEn: ['Kanya Sankranti', 'Vishwakarma Puja', 'National Science Day'],
    ),
    20840603: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['संविधान दिवस'],
      eventsEn: ['Constitution Day'],
    ),
    20840606: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['जितियापर्व (महिला कर्मचारीहरूलाई मात्र)'],
      eventsEn: ['Jitiya Festival (Women Employees Only)'],
    ),
    20840613: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['घटस्थापना व्रत', 'नवरात्र आरम्भ'],
      eventsEn: ['Ghatasthapana Brata', 'Navaratri Start'],
    ),
    20840615: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['राष्ट्रिय चलचित्र दिवस'],
      eventsEn: ['National Film Day'],
    ),
    20840619: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['फूलपाती', 'दशैं बिदा'],
      eventsEn: ['Fulpati', 'Dashain Holiday'],
    ),
    20840620: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['दशैं बिदा'],
      eventsEn: ['Dashain Holiday'],
    ),
    20840621: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['महाअष्टमी व्रत', 'कालरात्रि'],
      eventsEn: ['Maha Ashtami Brata', 'Kalaratri'],
    ),
    20840622: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['महानवमी व्रत'],
      eventsEn: ['Maha Navami Brata'],
    ),
    20840623: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['विजया दशमी', 'देवी विसर्जन'],
      eventsEn: ['Vijaya Dashami', 'Devi Visarjan'],
    ),
    20840624: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['पापांकुशा एकादशी व्रत', 'दशैं बिदा'],
      eventsEn: ['Papankusha Ekadashi Brata', 'Dashain Holiday'],
    ),
    20840625: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['दशैं बिदा'],
      eventsEn: ['Dashain Holiday'],
    ),
    20840627: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['कोजाग्रत व्रत', 'पूर्णिमा व्रत'],
      eventsEn: ['Kojagrat Brata', 'Purnima Brata'],
    ),
    20840701: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['तुला संक्रान्ति'],
      eventsEn: ['Tula Sankranti'],
    ),
    20840710: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['धन त्रयोदशी व्रत (धनतेरस)'],
      eventsEn: ['Dhanteras'],
    ),
    20840711: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['काग तिहार', 'धनवन्तरी जयन्ती'],
      eventsEn: ['Kag Tihar', 'Dhanvantari Jayanti'],
    ),
    20840712: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['लक्ष्मी पूजा', 'कुकुर तिहार', 'नरक चतुर्दशी', 'लक्ष्मीप्रसाद देवकोटा जयन्ती'],
      eventsEn: ['Laxmi Puja', 'Kukur Tihar', 'Narak Chaturdashi', 'Laxmiprasad Devkota Jayanti'],
    ),
    20840713: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['गोवर्धन पूजा', 'गाईगोरु पूजा', 'म्हपूजा', 'हलि तिहार', 'नेपाल सम्वत ११४८'],
      eventsEn: ['Govardhan Puja', 'Gai Goru Puja', 'Mha Puja', 'Hali Tihar', 'Nepal Sambat 1148'],
    ),
    20840714: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['भाइटीका', 'किजा पूजा'],
      eventsEn: ['Bhai Tika', 'Kija Puja'],
    ),
    20840715: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['तिहार बिदा'],
      eventsEn: ['Tihar Holiday'],
    ),
    20840718: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['छठ पर्व'],
      eventsEn: ['Chhath Festival'],
    ),
    20840725: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['महागुरु फाल्गुनन्द जयन्ती (किराँत धर्मावलम्बीहरूलाई मात्र)'],
      eventsEn: ['Mahaguru Phalgunanda Jayanti (Kirats Only)'],
    ),
    20840728: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['गुरु नानक जयन्ती (सिख धर्मावलम्बीहरूलाई मात्र)', 'सकिमना पुन्हि', 'पूर्णिमा व्रत'],
      eventsEn: ['Guru Nanak Jayanti (Sikhs Only)', 'Sakimna Punhi', 'Purnima Brata'],
    ),
    20840801: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['वृश्चिक संक्रान्ति'],
      eventsEn: ['Vrischik Sankranti'],
    ),
    20840817: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['अन्तर्राष्ट्रिय अपाङ्ग दिवस (विशेष क्षमता भएका कर्मचारीलाई मात्र)'],
      eventsEn: ['International Day of Persons with Disabilities (Special Ability Staff Only)'],
    ),
    20840827: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['उधौली पर्व', 'य:मरि पुन्हि', 'धान्यपूर्णिमा', 'ज्यापु दिवस'],
      eventsEn: ['Udhauli Festival', 'Yomari Punhi', 'Dhanya Purnima', 'Jyapu Day'],
    ),
    20840901: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['धनु संक्रान्ति'],
      eventsEn: ['Dhanu Sankranti'],
    ),
    20840909: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['क्रिसमस-डे'],
      eventsEn: ['Christmas Day'],
    ),
    20840915: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['तमु ल्होसार'],
      eventsEn: ['Tamu Losar'],
    ),
    20840916: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['नयाँ वर्ष २०२८', 'टोपी दिवस'],
      eventsEn: ['New Year 2028', 'Topi Day'],
    ),
    20840927: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['पृथ्वी जयन्ती', 'राष्ट्रिय एकता दिवस'],
      eventsEn: ['Prithvi Jayanti', 'National Unity Day'],
    ),
    20841001: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['माघे संक्रान्ति', 'घ्यु चाकु खाने दिन', 'उत्तरायण आरम्भ'],
      eventsEn: ['Maghe Sankranti', 'Ghiu Chaku Khane Din', 'Uttarayan Start'],
    ),
    20841013: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['सोनाम ल्होछार'],
      eventsEn: ['Sonam Lhochar'],
    ),
    20841016: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['शहीद दिवस'],
      eventsEn: ['Martyrs Day'],
    ),
    20841018: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['वसन्तपञ्चमी व्रत', 'सरस्वती पूजा (शिक्षण संस्था बिदा)'],
      eventsEn: ['Vasanta Panchami Brata', 'Saraswati Puja (Educational Institution Holiday)'],
    ),
    20841107: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['प्रजातन्त्र दिवस'],
      eventsEn: ['Democracy Day'],
    ),
    20841111: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['महाशिवरात्रि', 'नेपाली सेना दिवस'],
      eventsEn: ['Maha Shivaratri', 'Nepal Army Day'],
    ),
    20841114: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['ग्याल्पो ल्होसार'],
      eventsEn: ['Gyalpo Losar'],
    ),
    20841115: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['ईद उल फितर'],
      eventsEn: ['Eid ul-Fitr'],
    ),
    20841125: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['अन्तर्राष्ट्रिय नारी दिवस'],
      eventsEn: ["International Women's Day"],
    ),
    20841127: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['फागु पुर्णिमा (पहाडी जिल्ला)'],
      eventsEn: ['Fagu Purnima Holi (Hill Districts)'],
    ),
    20841128: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['फागु पुर्णिमा (तराई होली)'],
      eventsEn: ['Fagu Purnima Holi (Terai)'],
    ),
    20841201: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['मीन संक्रान्ति'],
      eventsEn: ['Meena Sankranti'],
    ),
    20841212: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['घोडेजात्रा (काठमाडौँ उपत्यका बिदा)'],
      eventsEn: ['Ghode Jatra (Kathmandu Valley Holiday)'],
    ),
    20841221: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['चैते दशैँ'],
      eventsEn: ['Chaite Dashain'],
    ),
    20841222: BsPatroOverride(
      isHoliday: true,
      eventsNp: ['रामनवमी व्रत'],
      eventsEn: ['Ram Navami Brata'],
    ),
    20841227: BsPatroOverride(
      isHoliday: false,
      eventsNp: ['हनुमान जयन्ती', 'पूर्णिमा व्रत', 'बालाजु बाइस धारा मेला'],
      eventsEn: ['Hanuman Jayanti', 'Purnima Brata', 'Balaju Bais Dhara Mela'],
    ),
  };

  /// Returns an override entry if [key] (`year * 10000 + month * 100 + day`) has curated data.
  static BsPatroOverride? overrideForKey(int key) => _overrides[key];

  /// Computes approximate sunrise tithi `(nepali, english)` in Nepal Standard Time for [adDate].
  static (String, String) astronomicalTithiForAd(DateTime adDate) {
    var y = adDate.year;
    var m = adDate.month;
    final d = adDate.day;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = y ~/ 100;
    final b = 2 - a + (a ~/ 4);
    // ~06:10 NPT (00:25 UTC) Kathmandu morning sunrise reference.
    final jd = (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        d +
        b -
        1524.5 +
        (0.4 / 24.0);

    final n = jd - 2451545.0;
    final sunMean = (280.460 + 0.9856474 * n) % 360.0;
    final sunAnomaly = _degToRad((357.528 + 0.9856003 * n) % 360.0);
    final sunLon = (sunMean + 1.915 * math.sin(sunAnomaly) + 0.020 * math.sin(2 * sunAnomaly)) % 360.0;

    final t = n / 36525.0;
    final moonMean = (218.3164477 + 481267.88123421 * t) % 360.0;
    final moonElong = _degToRad((297.8501921 + 445267.1114034 * t) % 360.0);
    final solarAnomaly = _degToRad((357.5291092 + 35999.0502909 * t) % 360.0);
    final lunarAnomaly = _degToRad((134.9633964 + 477198.8675055 * t) % 360.0);
    final argLat = _degToRad((93.2720950 + 483202.0175233 * t) % 360.0);

    final moonLon = (moonMean +
            6.288774 * math.sin(lunarAnomaly) +
            1.274027 * math.sin(2 * moonElong - lunarAnomaly) +
            0.658314 * math.sin(2 * moonElong) +
            0.213618 * math.sin(2 * lunarAnomaly) -
            0.185116 * math.sin(solarAnomaly) -
            0.114332 * math.sin(2 * argLat) +
            0.058793 * math.sin(2 * moonElong - 2 * lunarAnomaly) +
            0.057066 * math.sin(2 * moonElong - solarAnomaly - lunarAnomaly) +
            0.053322 * math.sin(2 * moonElong + lunarAnomaly) +
            0.045758 * math.sin(2 * moonElong - solarAnomaly) -
            0.040923 * math.sin(solarAnomaly - lunarAnomaly) -
            0.034720 * math.sin(moonElong) -
            0.030383 * math.sin(solarAnomaly + lunarAnomaly)) %
        360.0;

    final elongation = (moonLon - sunLon + 360.0) % 360.0;
    final tithiIndex = (elongation ~/ 12.0) + 1; // 1..30

    if (tithiIndex == 15) return ('पूर्णिमा', 'Purnima');
    if (tithiIndex == 30) return ('औंसी', 'Aunsi');
    final halfIndex = tithiIndex <= 14 ? tithiIndex - 1 : tithiIndex - 16;
    return _tithiNames[halfIndex];
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  static const List<(String, String)> _tithiNames = [
    ('प्रतिपदा', 'Pratipadha'),
    ('द्वितीया', 'Dwitiya'),
    ('तृतिया', 'Tritiya'),
    ('चतुर्थी', 'Chaturthi'),
    ('पञ्चमी', 'Panchami'),
    ('षष्ठी', 'Shashthi'),
    ('सप्तमी', 'Saptami'),
    ('अष्टमी', 'Ashtami'),
    ('नवमी', 'Navami'),
    ('दशमी', 'Dashami'),
    ('एकादशी', 'Ekadashi'),
    ('द्वादशी', 'Dwadashi'),
    ('त्रयोदशी', 'Trayodashi'),
    ('चतुर्दशी', 'Chaturdashi'),
  ];
}
