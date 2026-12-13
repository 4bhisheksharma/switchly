package app.utils.switchly.calendar

import java.time.LocalDate
import kotlin.math.PI
import kotlin.math.floor
import kotlin.math.sin

internal data class BsPatroOverride(
    val isHoliday: Boolean,
    val eventsNp: List<String>,
    val eventsEn: List<String>,
)

/**
 * Curated holiday/festival overrides and BS 2084+ astronomical tithi computation.
 *
 * Mirrors `lib/features/calendar/data/bs_patro_corrections.dart` so Quick Settings tiles,
 * Home Screen widgets, and the in-app calendar show identical, verified metadata.
 */
internal object BsPatroCorrections {
    private val overrides: Map<Int, BsPatroOverride> = mapOf(
        // BS 2082 fixes
        20820617 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("दशैं बिदा", "पापांकुशा एकादशी व्रत", "विश्व मुस्कान दिवस"),
            eventsEn = listOf("Dashain Holiday", "Papankusha Ekadashi Brata", "World Smile Day"),
        ),

        // BS 2083 fixes
        20830214 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("बक्र ईद (उल-अजहा)", "प्रदोष व्रत"),
            eventsEn = listOf("Bakra Eid (Eid ul-Adha)", "Pradosh Brata"),
        ),
        20830306 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf(
                "भोटो जात्रा (काठमाडौँ उपत्यका बिदा)",
                "सिथि नख:",
                "कुमारषष्ठी",
                "विश्व शरणार्थी दिवस",
            ),
            eventsEn = listOf(
                "Bhoto Jatra (Valley Holiday)",
                "Sithi Nakha",
                "Kumar Shashthi",
                "World Refugee Day",
            ),
        ),
        20830702 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("दशैं बिदा (महाअष्टमी)"),
            eventsEn = listOf("Dashain Holiday"),
        ),
        20830706 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("दशैं बिदा", "प्रदोष व्रत"),
            eventsEn = listOf("Dashain Holiday", "Pradosh Brata"),
        ),
        20830719 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("रमा एकादशी व्रत"),
            eventsEn = listOf("Rama Ekadashi Brata"),
        ),
        20830723 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("गाई पूजा (तिहार बिदा)", "तिहार बिदा", "विश्व स्वतन्त्रता दिवस"),
            eventsEn = listOf("Gai Puja (Tihar Holiday)", "Tihar Holiday", "World Freedom Day"),
        ),
        20830726 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("तिहार बिदा", "विश्व निमोनिया दिवस"),
            eventsEn = listOf("Tihar Holiday", "World Pneumonia Day"),
        ),
        20830816 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("अन्तर्राष्ट्रिय दासता उन्मूलन दिवस"),
            eventsEn = listOf("International Day for the Abolition of Slavery"),
        ),
        20830818 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("उत्पतिका एकादशी व्रत"),
            eventsEn = listOf("Utpattika Ekadashi Brata"),
        ),
        20830909 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("उधौली पर्व", "य:मरि पुन्हि", "धान्यपूर्णिमा", "ज्यापु दिवस"),
            eventsEn = listOf("Udhauli Festival", "Yomari Punhi", "Dhanya Purnima", "Jyapu Day"),
        ),
        20831126 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("ईद उल फितर"),
            eventsEn = listOf("Eid ul-Fitr"),
        ),

        // BS 2084 holidays & major festivals (aligned with BsMonthData)
        20840101 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("नयाँ वर्ष २०८४", "चैते दशैँ", "मेष संक्रान्ति", "बिस्का: जात्रा"),
            eventsEn = listOf("New Year 2084", "Chaite Dashain", "Mesh Sankranti", "Bisket Jatra"),
        ),
        20840102 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("रामनवमी व्रत", "विश्व कला दिवस"),
            eventsEn = listOf("Ram Navami Brata", "World Art Day"),
        ),
        20840105 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("विश्व सम्पदा दिवस"),
            eventsEn = listOf("World Heritage Day"),
        ),
        20840108 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("हनुमान जयन्ती", "पूर्णिमा व्रत", "छन्द दिवस"),
            eventsEn = listOf("Hanuman Jayanti", "Purnima Brata", "Chhanda Day"),
        ),
        20840111 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("लोकतन्त्र दिवस"),
            eventsEn = listOf("Democracy Day (Loktantra Diwas)"),
        ),
        20840118 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("अन्तर्राष्ट्रिय श्रमिक दिवस"),
            eventsEn = listOf("International Labour Day"),
        ),
        20840123 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("मातातीर्थ औंसी (आमाको मुख हेर्ने दिन)"),
            eventsEn = listOf("Mother's Day (Matatirtha Aunsi)"),
        ),
        20840126 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("अक्षय तृतीया"),
            eventsEn = listOf("Akshaya Tritiya"),
        ),
        20840201 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("वृष संक्रान्ति", "अन्तर्राष्ट्रिय परिवार दिवस"),
            eventsEn = listOf("Vrisha Sankranti", "International Day of Families"),
        ),
        20840203 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("बक्र ईद (उल-अजहा)"),
            eventsEn = listOf("Bakra Eid (Eid ul-Adha)"),
        ),
        20840206 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("बुद्ध जयन्ती", "उभौली पर्व", "चण्डी पूर्णिमा"),
            eventsEn = listOf("Buddha Jayanti", "Ubhauli Festival", "Chandi Purnima"),
        ),
        20840215 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("गणतन्त्र दिवस", "सगरमाथा दिवस"),
            eventsEn = listOf("Republic Day", "Sagarmatha Day"),
        ),
        20840222 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("विश्व वातावरण दिवस"),
            eventsEn = listOf("World Environment Day"),
        ),
        20840227 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("सिथि नख:"),
            eventsEn = listOf("Sithi Nakha"),
        ),
        20840301 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("मिथुन संक्रान्ति"),
            eventsEn = listOf("Mithuna Sankranti"),
        ),
        20840315 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("राष्ट्रिय धान दिवस", "दहीचिउरा खाने दिन"),
            eventsEn = listOf("National Rice Day", "Dahi Chiura Eating Day"),
        ),
        20840329 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("भानु जयन्ती"),
            eventsEn = listOf("Bhanu Jayanti"),
        ),
        20840401 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("साउने सङ्क्रान्ति", "लुतो फाल्ने दिन"),
            eventsEn = listOf("Saune Sankranti", "Luto Falne Din"),
        ),
        20840402 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("गुरु पुर्णिमा व्रत", "व्यास जयन्ती"),
            eventsEn = listOf("Guru Purnima Brata", "Vyas Jayanti"),
        ),
        20840415 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("खीर खाने दिन"),
            eventsEn = listOf("Kheer Khane Din"),
        ),
        20840422 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("नागपञ्चमी"),
            eventsEn = listOf("Nag Panchami"),
        ),
        20840432 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("जनै पूर्णिमा", "रक्षा बन्धन", "क्वाति खाने दिन", "ऋषितर्पणी", "संस्कृत दिवस"),
            eventsEn = listOf("Janai Purnima", "Raksha Bandhan", "Kwati Eating Day", "Rishitarpani", "Sanskrit Day"),
        ),
        20840501 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("गाईजात्रा (काठमाडौँ उपत्यका बिदा)", "सिंह संक्रान्ति"),
            eventsEn = listOf("Gaijatra (Kathmandu Valley Holiday)", "Simha Sankranti"),
        ),
        20840508 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("श्रीकृष्ण जन्माष्टमी"),
            eventsEn = listOf("Shree Krishna Janmashtami"),
        ),
        20840514 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("कुशे औंसी", "बुबाको मुख हेर्ने दिन", "मोतीराम भट्ट जन्मजयन्ती"),
            eventsEn = listOf("Kushe Aunsi", "Father's Day (Kushe Aunsi)", "Motiram Bhatta Jayanti"),
        ),
        20840515 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("गौरा पर्व (सम्बन्धित समुदायलाई मात्र)"),
            eventsEn = listOf("Gaura Festival (Community Only)"),
        ),
        20840516 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("दर खाने दिन"),
            eventsEn = listOf("Daar Khane Din"),
        ),
        20840517 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("हरितालिका तीज (महिला कर्मचारीहरूलाई मात्र)"),
            eventsEn = listOf("Haritalika Teej (Women Employees Only)"),
        ),
        20840518 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("गणेश चतुर्थी"),
            eventsEn = listOf("Ganesh Chaturthi"),
        ),
        20840519 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("ऋषिपञ्चमी व्रत"),
            eventsEn = listOf("Rishi Panchami Brata"),
        ),
        20840522 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("निजामती सेवा दिवस"),
            eventsEn = listOf("Civil Service Day"),
        ),
        20840528 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("इन्द्रजात्रा (काठमाडौँ उपत्यका बिदा)", "अनन्त चतुर्दशी व्रत"),
            eventsEn = listOf("Indra Jatra (Kathmandu Valley Holiday)", "Ananta Chaturdashi Brata"),
        ),
        20840529 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("राष्ट्रिय बाल दिवस"),
            eventsEn = listOf("National Children's Day"),
        ),
        20840601 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("कन्या संक्रान्ति", "विश्वकर्मा पूजा", "राष्ट्रिय विज्ञान दिवस"),
            eventsEn = listOf("Kanya Sankranti", "Vishwakarma Puja", "National Science Day"),
        ),
        20840603 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("संविधान दिवस"),
            eventsEn = listOf("Constitution Day"),
        ),
        20840606 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("जितियापर्व (महिला कर्मचारीहरूलाई मात्र)"),
            eventsEn = listOf("Jitiya Festival (Women Employees Only)"),
        ),
        20840613 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("घटस्थापना व्रत", "नवरात्र आरम्भ"),
            eventsEn = listOf("Ghatasthapana Brata", "Navaratri Start"),
        ),
        20840615 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("राष्ट्रिय चलचित्र दिवस"),
            eventsEn = listOf("National Film Day"),
        ),
        20840619 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("फूलपाती", "दशैं बिदा"),
            eventsEn = listOf("Fulpati", "Dashain Holiday"),
        ),
        20840620 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("दशैं बिदा"),
            eventsEn = listOf("Dashain Holiday"),
        ),
        20840621 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("महाअष्टमी व्रत", "कालरात्रि"),
            eventsEn = listOf("Maha Ashtami Brata", "Kalaratri"),
        ),
        20840622 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("महानवमी व्रत"),
            eventsEn = listOf("Maha Navami Brata"),
        ),
        20840623 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("विजया दशमी", "देवी विसर्जन"),
            eventsEn = listOf("Vijaya Dashami", "Devi Visarjan"),
        ),
        20840624 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("पापांकुशा एकादशी व्रत", "दशैं बिदा"),
            eventsEn = listOf("Papankusha Ekadashi Brata", "Dashain Holiday"),
        ),
        20840625 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("दशैं बिदा"),
            eventsEn = listOf("Dashain Holiday"),
        ),
        20840627 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("कोजाग्रत व्रत", "पूर्णिमा व्रत"),
            eventsEn = listOf("Kojagrat Brata", "Purnima Brata"),
        ),
        20840701 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("तुला संक्रान्ति"),
            eventsEn = listOf("Tula Sankranti"),
        ),
        20840710 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("धन त्रयोदशी व्रत (धनतेरस)"),
            eventsEn = listOf("Dhanteras"),
        ),
        20840711 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("काग तिहार", "धनवन्तरी जयन्ती"),
            eventsEn = listOf("Kag Tihar", "Dhanvantari Jayanti"),
        ),
        20840712 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("लक्ष्मी पूजा", "कुकुर तिहार", "नरक चतुर्दशी", "लक्ष्मीप्रसाद देवकोटा जयन्ती"),
            eventsEn = listOf("Laxmi Puja", "Kukur Tihar", "Narak Chaturdashi", "Laxmiprasad Devkota Jayanti"),
        ),
        20840713 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("गोवर्धन पूजा", "गाईगोरु पूजा", "म्हपूजा", "हलि तिहार", "नेपाल सम्वत ११४८"),
            eventsEn = listOf("Govardhan Puja", "Gai Goru Puja", "Mha Puja", "Hali Tihar", "Nepal Sambat 1148"),
        ),
        20840714 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("भाइटीका", "किजा पूजा"),
            eventsEn = listOf("Bhai Tika", "Kija Puja"),
        ),
        20840715 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("तिहार बिदा"),
            eventsEn = listOf("Tihar Holiday"),
        ),
        20840718 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("छठ पर्व"),
            eventsEn = listOf("Chhath Festival"),
        ),
        20840725 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("महागुरु फाल्गुनन्द जयन्ती (किराँत धर्मावलम्बीहरूलाई मात्र)"),
            eventsEn = listOf("Mahaguru Phalgunanda Jayanti (Kirats Only)"),
        ),
        20840728 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("गुरु नानक जयन्ती (सिख धर्मावलम्बीहरूलाई मात्र)", "सकिमना पुन्हि", "पूर्णिमा व्रत"),
            eventsEn = listOf("Guru Nanak Jayanti (Sikhs Only)", "Sakimna Punhi", "Purnima Brata"),
        ),
        20840801 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("वृश्चिक संक्रान्ति"),
            eventsEn = listOf("Vrischik Sankranti"),
        ),
        20840817 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("अन्तर्राष्ट्रिय अपाङ्ग दिवस (विशेष क्षमता भएका कर्मचारीलाई मात्र)"),
            eventsEn = listOf("International Day of Persons with Disabilities (Special Ability Staff Only)"),
        ),
        20840827 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("उधौली पर्व", "य:मरि पुन्हि", "धान्यपूर्णिमा", "ज्यापु दिवस"),
            eventsEn = listOf("Udhauli Festival", "Yomari Punhi", "Dhanya Purnima", "Jyapu Day"),
        ),
        20840901 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("धनु संक्रान्ति"),
            eventsEn = listOf("Dhanu Sankranti"),
        ),
        20840909 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("क्रिसमस-डे"),
            eventsEn = listOf("Christmas Day"),
        ),
        20840915 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("तमु ल्होसार"),
            eventsEn = listOf("Tamu Losar"),
        ),
        20840916 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("नयाँ वर्ष २०२८", "टोपी दिवस"),
            eventsEn = listOf("New Year 2028", "Topi Day"),
        ),
        20840927 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("पृथ्वी जयन्ती", "राष्ट्रिय एकता दिवस"),
            eventsEn = listOf("Prithvi Jayanti", "National Unity Day"),
        ),
        20841001 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("माघे संक्रान्ति", "घ्यु चाकु खाने दिन", "उत्तरायण आरम्भ"),
            eventsEn = listOf("Maghe Sankranti", "Ghiu Chaku Khane Din", "Uttarayan Start"),
        ),
        20841013 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("सोनाम ल्होछार"),
            eventsEn = listOf("Sonam Lhochar"),
        ),
        20841016 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("शहीद दिवस"),
            eventsEn = listOf("Martyrs Day"),
        ),
        20841018 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("वसन्तपञ्चमी व्रत", "सरस्वती पूजा (शिक्षण संस्था बिदा)"),
            eventsEn = listOf("Vasanta Panchami Brata", "Saraswati Puja (Educational Institution Holiday)"),
        ),
        20841107 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("प्रजातन्त्र दिवस"),
            eventsEn = listOf("Democracy Day"),
        ),
        20841111 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("महाशिवरात्रि", "नेपाली सेना दिवस"),
            eventsEn = listOf("Maha Shivaratri", "Nepal Army Day"),
        ),
        20841114 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("ग्याल्पो ल्होसार"),
            eventsEn = listOf("Gyalpo Losar"),
        ),
        20841115 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("ईद उल फितर"),
            eventsEn = listOf("Eid ul-Fitr"),
        ),
        20841125 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("अन्तर्राष्ट्रिय नारी दिवस"),
            eventsEn = listOf("International Women's Day"),
        ),
        20841127 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("फागु पुर्णिमा (पहाडी जिल्ला)"),
            eventsEn = listOf("Fagu Purnima Holi (Hill Districts)"),
        ),
        20841128 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("फागु पुर्णिमा (तराई होली)"),
            eventsEn = listOf("Fagu Purnima Holi (Terai)"),
        ),
        20841201 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("मीन संक्रान्ति"),
            eventsEn = listOf("Meena Sankranti"),
        ),
        20841212 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("घोडेजात्रा (काठमाडौँ उपत्यका बिदा)"),
            eventsEn = listOf("Ghode Jatra (Kathmandu Valley Holiday)"),
        ),
        20841221 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("चैते दशैँ"),
            eventsEn = listOf("Chaite Dashain"),
        ),
        20841222 to BsPatroOverride(
            isHoliday = true,
            eventsNp = listOf("रामनवमी व्रत"),
            eventsEn = listOf("Ram Navami Brata"),
        ),
        20841227 to BsPatroOverride(
            isHoliday = false,
            eventsNp = listOf("हनुमान जयन्ती", "पूर्णिमा व्रत", "बालाजु बाइस धारा मेला"),
            eventsEn = listOf("Hanuman Jayanti", "Purnima Brata", "Balaju Bais Dhara Mela"),
        ),
    )

    private val tithiNames = listOf(
        "प्रतिपदा" to "Pratipadha",
        "द्वितीया" to "Dwitiya",
        "तृतिया" to "Tritiya",
        "चतुर्थी" to "Chaturthi",
        "पञ्चमी" to "Panchami",
        "षष्ठी" to "Shashthi",
        "सप्तमी" to "Saptami",
        "अष्टमी" to "Ashtami",
        "नवमी" to "Navami",
        "दशमी" to "Dashami",
        "एकादशी" to "Ekadashi",
        "द्वादशी" to "Dwadashi",
        "त्रयोदशी" to "Trayodashi",
        "चतुर्दशी" to "Chaturdashi",
    )

    fun overrideForKey(key: Int): BsPatroOverride? = overrides[key]

    fun astronomicalTithiForAd(adDate: LocalDate): Pair<String, String> {
        var y = adDate.year
        var m = adDate.monthValue
        val d = adDate.dayOfMonth
        if (m <= 2) {
            y -= 1
            m += 12
        }
        val a = y / 100
        val b = 2 - a + (a / 4)
        val jd = floor(365.25 * (y + 4716)) +
            floor(30.6001 * (m + 1)) +
            d +
            b -
            1524.5 +
            (0.4 / 24.0)

        val n = jd - 2451545.0
        val sunMean = positiveMod(280.460 + 0.9856474 * n, 360.0)
        val sunAnomaly = toRad(positiveMod(357.528 + 0.9856003 * n, 360.0))
        val sunLon = positiveMod(sunMean + 1.915 * sin(sunAnomaly) + 0.020 * sin(2 * sunAnomaly), 360.0)

        val t = n / 36525.0
        val moonMean = positiveMod(218.3164477 + 481267.88123421 * t, 360.0)
        val moonElong = toRad(positiveMod(297.8501921 + 445267.1114034 * t, 360.0))
        val solarAnomaly = toRad(positiveMod(357.5291092 + 35999.0502909 * t, 360.0))
        val lunarAnomaly = toRad(positiveMod(134.9633964 + 477198.8675055 * t, 360.0))
        val argLat = toRad(positiveMod(93.2720950 + 483202.0175233 * t, 360.0))

        val moonLon = positiveMod(
            moonMean +
                6.288774 * sin(lunarAnomaly) +
                1.274027 * sin(2 * moonElong - lunarAnomaly) +
                0.658314 * sin(2 * moonElong) +
                0.213618 * sin(2 * lunarAnomaly) -
                0.185116 * sin(solarAnomaly) -
                0.114332 * sin(2 * argLat) +
                0.058793 * sin(2 * moonElong - 2 * lunarAnomaly) +
                0.057066 * sin(2 * moonElong - solarAnomaly - lunarAnomaly) +
                0.053322 * sin(2 * moonElong + lunarAnomaly) +
                0.045758 * sin(2 * moonElong - solarAnomaly) -
                0.040923 * sin(solarAnomaly - lunarAnomaly) -
                0.034720 * sin(moonElong) -
                0.030383 * sin(solarAnomaly + lunarAnomaly),
            360.0,
        )

        val elongation = positiveMod(moonLon - sunLon, 360.0)
        val tithiIndex = (elongation / 12.0).toInt() + 1

        if (tithiIndex == 15) return "पूर्णिमा" to "Purnima"
        if (tithiIndex == 30) return "औंसी" to "Aunsi"
        val halfIndex = if (tithiIndex <= 14) tithiIndex - 1 else tithiIndex - 16
        return tithiNames[halfIndex]
    }

    private fun positiveMod(value: Double, mod: Double): Double {
        val rem = value % mod
        return if (rem < 0) rem + mod else rem
    }

    private fun toRad(deg: Double): Double = deg * (PI / 180.0)
}
