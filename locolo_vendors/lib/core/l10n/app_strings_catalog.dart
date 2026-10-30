part of 'app_strings.dart';

/// Additional [AppStrings] copy — plan features, Help & Support content,
/// Add-Product form chrome, and misc strings.
///
/// Kept as a separate `part` file so `app_strings.dart` doesn't become
/// unwieldy. `_t` is a private (library-private) instance method on
/// [AppStrings], so it is reachable here too since this file is `part of`
/// the same library.
extension AppStringsCatalog on AppStrings {
  // ============================================================
  // A) Plan features (landing + subscription)
  // ============================================================

  List<String> get basicPlanFeatures => [
        _t(
          'Upload up to 25 products',
          'Upto 25 products upload karo',
          '25 उत्पाद तक अपलोड करें',
        ),
        _t(
          'Upto 25 product featuring',
          'Upto 25 product featuring milegi',
          '25 उत्पाद तक फ़ीचरिंग',
        ),
        _t(
          'Online presence',
          'Online presence milegi',
          'ऑनलाइन उपस्थिति',
        ),
        _t(
          'Shop analytics',
          'Shop analytics milegi',
          'दुकान एनालिटिक्स',
        ),
      ];

  List<String> get standardPlanFeatures => [
        _t(
          'Upto 7 categories',
          'Upto 7 categories milegi',
          '7 श्रेणियाँ तक',
        ),
        _t(
          'Upto 30 products in each category',
          'Har category mein upto 30 products',
          'हर श्रेणी में 30 उत्पाद तक',
        ),
        _t(
          '1 professional edited image of the product',
          'Product ki 1 professional edited image',
          'उत्पाद की 1 प्रोफ़ेशनल एडिटेड इमेज',
        ),
        _t(
          'Product featuring',
          'Product featuring milegi',
          'उत्पाद फ़ीचरिंग',
        ),
      ];

  List<String> get goldPlanFeatures => [
        _t(
          'Upto 14 + 1 category',
          'Upto 14 + 1 category milegi',
          '14 + 1 श्रेणी तक',
        ),
        _t(
          'Priority in enquiries',
          'Enquiries mein priority milegi',
          'पूछताछ में प्राथमिकता',
        ),
        _t(
          'All professional images for the product',
          'Product ki saari professional images',
          'उत्पाद की सभी प्रोफ़ेशनल इमेज',
        ),
        _t(
          'Best seller badge',
          'Best seller badge milega',
          'बेस्ट सेलर बैज',
        ),
      ];

  // ============================================================
  // B) Help / Support content
  // ============================================================

  // —— Welcome ——
  String get helpWelcomeText => _t(
        'Thank you for choosing Lane Cart. Our platform helps local businesses '
            'connect with customers by allowing vendors to register their shops, '
            'showcase products, and receive orders efficiently. We are committed '
            'to providing a secure, reliable, and transparent experience for '
            'every vendor.',
        'Lane Cart choose karne ke liye shukriya. Hamara platform local '
            'businesses ko customers se judne mein madad karta hai — vendors '
            'apni shop register kar sakte hain, products dikha sakte hain, aur '
            'efficiently orders receive kar sakte hain. Hum har vendor ke liye '
            'secure, reliable aur transparent experience dene ke liye committed '
            'hain.',
        'लेन कार्ट चुनने के लिए धन्यवाद। हमारा प्लेटफ़ॉर्म स्थानीय व्यवसायों को '
            'ग्राहकों से जोड़ने में मदद करता है — विक्रेता अपनी दुकान पंजीकृत कर '
            'सकते हैं, उत्पाद प्रदर्शित कर सकते हैं, और कुशलता से ऑर्डर प्राप्त कर '
            'सकते हैं। हम हर विक्रेता के लिए सुरक्षित, भरोसेमंद और पारदर्शी अनुभव '
            'देने के लिए प्रतिबद्ध हैं।',
      );

  // —— Terms & Conditions ——
  String get helpTermsTitle =>
      _t('Terms of Service', 'Terms of Service', 'सेवा की शर्तें');
  String get helpTermsIntro => _t(
        'By using Lane Cart, you agree to comply with these Terms & Conditions.',
        'Lane Cart use karke aap in Terms & Conditions se agree karte hain.',
        'लेन कार्ट का उपयोग करके, आप इन नियमों और शर्तों का पालन करने के लिए '
            'सहमत होते हैं।',
      );
  String get helpTermsVendorRespHeading => _t(
        'Vendor Responsibilities',
        'Vendor Responsibilities',
        'विक्रेता की ज़िम्मेदारियाँ',
      );
  String get helpTermsVendorResp1 => _t(
        'Vendors must provide accurate shop information during registration.',
        'Vendors ko registration ke time sahi shop information deni hogi.',
        'विक्रेताओं को पंजीकरण के दौरान सटीक दुकान जानकारी देनी होगी।',
      );
  String get helpTermsVendorResp2 => _t(
        'Products listed on Lane Cart must be genuine and legally permitted for sale.',
        'Lane Cart pe listed products genuine aur legally sale ke liye allowed hone chahiye.',
        'लेन कार्ट पर सूचीबद्ध उत्पाद असली और कानूनी रूप से बिक्री योग्य होने '
            'चाहिए।',
      );
  String get helpTermsVendorResp3 => _t(
        'Vendors are responsible for maintaining correct pricing, stock availability, and product descriptions.',
        'Vendors sahi pricing, stock availability aur product descriptions maintain karne ke zimmedar hain.',
        'विक्रेता सही कीमत, स्टॉक उपलब्धता और उत्पाद विवरण बनाए रखने के लिए '
            'ज़िम्मेदार हैं।',
      );
  String get helpTermsVendorResp4 => _t(
        'Vendors must process customer orders promptly and professionally.',
        'Vendors ko customer orders promptly aur professionally process karne honge.',
        'विक्रेताओं को ग्राहक ऑर्डर तेज़ी से और व्यावसायिक तरीके से प्रोसेस करना '
            'होगा।',
      );
  String get helpTermsVendorResp5 => _t(
        'Misleading information, fake products, or fraudulent activities may result in suspension or permanent account termination.',
        'Misleading information, fake products ya fraudulent activities se account suspend ya permanently band ho sakta hai.',
        'गुमराह करने वाली जानकारी, नकली उत्पाद या धोखाधड़ी की गतिविधियों से '
            'खाता निलंबित या स्थायी रूप से बंद हो सकता है।',
      );
  String get helpTermsAccountHeading =>
      _t('Account Usage', 'Account Usage', 'खाता उपयोग');
  String get helpTermsAccount1 => _t(
        'Each vendor is responsible for maintaining the confidentiality of their account credentials.',
        'Har vendor apne account credentials ki confidentiality maintain karne ke zimmedar hai.',
        'हर विक्रेता अपने खाते की जानकारी को गोपनीय रखने के लिए ज़िम्मेदार है।',
      );
  String get helpTermsAccount2 => _t(
        'Sharing login credentials with unauthorized persons is discouraged.',
        'Login credentials unauthorized logon ke saath share karna discourage kiya jaata hai.',
        'अनधिकृत व्यक्तियों के साथ लॉगिन जानकारी साझा करने की सलाह नहीं दी '
            'जाती।',
      );
  String get helpTermsAccount3 => _t(
        'Vendors are responsible for all activities performed through their account.',
        'Apne account se hone wali sabhi activities ke liye vendor zimmedar hai.',
        'विक्रेता अपने खाते से की गई सभी गतिविधियों के लिए ज़िम्मेदार हैं।',
      );
  String get helpTermsOrdersHeading =>
      _t('Orders', 'Orders', 'ऑर्डर');
  String get helpTermsOrders1 => _t(
        'Orders received through Lane Cart should be fulfilled within the promised timeline.',
        'Lane Cart se mile orders promised timeline ke andar fulfill karne chahiye.',
        'लेन कार्ट से प्राप्त ऑर्डर तय समय-सीमा के भीतर पूरे किए जाने चाहिए।',
      );
  String get helpTermsOrders2 => _t(
        'Vendors may reject orders only for valid reasons such as product unavailability or operational issues.',
        'Vendors orders sirf valid reasons jaise product unavailability ya operational issues ki wajah se reject kar sakte hain.',
        'विक्रेता केवल वैध कारणों से ही ऑर्डर अस्वीकार कर सकते हैं, जैसे उत्पाद '
            'अनुपलब्धता या परिचालन संबंधी समस्याएँ।',
      );
  String get helpTermsOrders3 => _t(
        'Repeated cancellations without valid reasons may affect account performance.',
        'Bina valid reason baar baar cancellation se account performance affect ho sakti hai.',
        'बिना वैध कारण बार-बार रद्द करने से खाते का प्रदर्शन प्रभावित हो सकता '
            'है।',
      );
  String get helpTermsPlatformHeading =>
      _t('Platform Rights', 'Platform Rights', 'प्लेटफ़ॉर्म अधिकार');
  String get helpTermsPlatform1 => _t(
        'Lane Cart reserves the right to remove products, suspend accounts, or terminate services if policies are violated.',
        'Policy violation hone par Lane Cart ko products remove, accounts suspend ya services terminate karne ka right hai.',
        'नीतियों का उल्लंघन होने पर लेन कार्ट को उत्पाद हटाने, खाते निलंबित '
            'करने या सेवाएँ बंद करने का अधिकार है।',
      );
  String get helpTermsPlatform2 => _t(
        'Lane Cart may update platform features and policies without prior notice.',
        'Lane Cart bina prior notice platform features aur policies update kar sakta hai.',
        'लेन कार्ट बिना पूर्व सूचना के प्लेटफ़ॉर्म सुविधाएँ और नीतियाँ अपडेट '
            'कर सकता है।',
      );

  // —— Privacy Policy ——
  String get helpPrivacyTitle =>
      _t('Privacy Policy', 'Privacy Policy', 'गोपनीयता नीति');
  String get helpPrivacyIntro => _t(
        'Your privacy is important to us.',
        'Aapki privacy hamare liye important hai.',
        'आपकी गोपनीयता हमारे लिए महत्वपूर्ण है।',
      );
  String get helpPrivacyCollectHeading => _t(
        'Information We Collect',
        'Information We Collect',
        'हम जो जानकारी इकट्ठा करते हैं',
      );
  String get helpPrivacyCollect1 =>
      _t('Shop Name', 'Shop Name', 'दुकान का नाम');
  String get helpPrivacyCollect2 =>
      _t('Owner Name', 'Owner Name', 'मालिक का नाम');
  String get helpPrivacyCollect3 =>
      _t('Contact Number', 'Contact Number', 'संपर्क नंबर');
  String get helpPrivacyCollect4 =>
      _t('Email Address', 'Email Address', 'ईमेल पता');
  String get helpPrivacyCollect5 =>
      _t('Business Address', 'Business Address', 'व्यवसाय का पता');
  String get helpPrivacyCollect6 => _t(
        'GST or Business Details (if applicable)',
        'GST ya Business Details (agar applicable ho)',
        'जीएसटी या व्यवसाय विवरण (यदि लागू हो)',
      );
  String get helpPrivacyCollect7 =>
      _t('Product Information', 'Product Information', 'उत्पाद जानकारी');
  String get helpPrivacyCollect8 =>
      _t('Order Information', 'Order Information', 'ऑर्डर जानकारी');
  String get helpPrivacyUseHeading => _t(
        'How We Use Your Information',
        'How We Use Your Information',
        'हम आपकी जानकारी का उपयोग कैसे करते हैं',
      );
  String get helpPrivacyUse1 => _t(
        'To verify your business.',
        'Aapke business verify karne ke liye.',
        'आपके व्यवसाय की पुष्टि करने के लिए।',
      );
  String get helpPrivacyUse2 => _t(
        'To process customer orders.',
        'Customer orders process karne ke liye.',
        'ग्राहक ऑर्डर प्रोसेस करने के लिए।',
      );
  String get helpPrivacyUse3 => _t(
        'To improve platform performance.',
        'Platform performance improve karne ke liye.',
        'प्लेटफ़ॉर्म प्रदर्शन बेहतर बनाने के लिए।',
      );
  String get helpPrivacyUse4 => _t(
        'To provide customer support.',
        'Customer support dene ke liye.',
        'ग्राहक सहायता प्रदान करने के लिए।',
      );
  String get helpPrivacyUse5 => _t(
        'To maintain platform security.',
        'Platform security maintain karne ke liye.',
        'प्लेटफ़ॉर्म सुरक्षा बनाए रखने के लिए।',
      );
  String get helpPrivacyCustomerHeading =>
      _t('Customer Privacy', 'Customer Privacy', 'ग्राहक गोपनीयता');
  String get helpPrivacyCustomerBody => _t(
        'Vendor partners will only receive the information required to fulfill an order. '
            'Customer information must not be copied, stored, sold, or used for marketing '
            'purposes outside the Lane Cart platform.',
        'Vendor partners ko sirf order fulfill karne ke liye zaroori information milegi. '
            'Customer information ko copy, store, sell ya Lane Cart platform ke bahar '
            'marketing ke liye use nahi karna chahiye.',
        'विक्रेता साझेदारों को केवल ऑर्डर पूरा करने के लिए आवश्यक जानकारी मिलेगी। '
            'ग्राहक की जानकारी को कॉपी, संग्रहित, बेचा या लेन कार्ट प्लेटफ़ॉर्म से बाहर '
            'मार्केटिंग के लिए उपयोग नहीं किया जाना चाहिए।',
      );
  String get helpPrivacyDataSecurityHeading =>
      _t('Data Security', 'Data Security', 'डेटा सुरक्षा');
  String get helpPrivacyDataSecurityBody => _t(
        'We use reasonable security measures to protect vendor and customer information. '
            'However, no online service can guarantee absolute security.',
        'Hum vendor aur customer information protect karne ke liye reasonable security '
            'measures use karte hain. Lekin koi bhi online service absolute security '
            'guarantee nahi kar sakti.',
        'हम विक्रेता और ग्राहक की जानकारी की सुरक्षा के लिए उचित सुरक्षा उपाय उपयोग '
            'करते हैं। हालाँकि, कोई भी ऑनलाइन सेवा पूर्ण सुरक्षा की गारंटी नहीं दे सकती।',
      );

  // —— Vendor Policy ——
  String get helpVendorPolicyTitle =>
      _t('Vendor Policy', 'Vendor Policy', 'विक्रेता नीति');
  String get helpVendorPolicyIntro => _t(
        'To maintain a trusted marketplace, every vendor must follow these guidelines.',
        'Trusted marketplace banaye rakhne ke liye har vendor ko ye guidelines follow karni hongi.',
        'एक भरोसेमंद बाज़ार बनाए रखने के लिए, हर विक्रेता को इन दिशानिर्देशों का '
            'पालन करना होगा।',
      );
  String get helpVendorPolicy1 => _t(
        'Upload only original product images.',
        'Sirf original product images upload karo.',
        'केवल मूल उत्पाद चित्र अपलोड करें।',
      );
  String get helpVendorPolicy2 => _t(
        'Keep product prices updated.',
        'Product prices updated rakho.',
        'उत्पाद की कीमतें अपडेट रखें।',
      );
  String get helpVendorPolicy3 => _t(
        'Maintain sufficient inventory.',
        'Sufficient inventory maintain karo.',
        'पर्याप्त इन्वेंटरी बनाए रखें।',
      );
  String get helpVendorPolicy4 => _t(
        'Deliver quality products.',
        'Quality products deliver karo.',
        'गुणवत्तापूर्ण उत्पाद पहुँचाएँ।',
      );
  String get helpVendorPolicy5 => _t(
        'Avoid misleading product descriptions.',
        'Misleading product descriptions se bacho.',
        'गुमराह करने वाले उत्पाद विवरण से बचें।',
      );
  String get helpVendorPolicy6 => _t(
        'Respond to customer orders within a reasonable time.',
        'Customer orders ka reasonable time mein response do.',
        'ग्राहक ऑर्डर का उचित समय के भीतर जवाब दें।',
      );
  String get helpVendorPolicy7 => _t(
        'Maintain professional behavior with customers.',
        'Customers ke saath professional behavior rakho.',
        'ग्राहकों के साथ व्यावसायिक व्यवहार बनाए रखें।',
      );
  String get helpVendorPolicyOutro => _t(
        'Violation of these policies may lead to warnings, temporary suspension, or permanent removal from the platform.',
        'In policies ka violation warnings, temporary suspension ya platform se permanent removal ki wajah ban sakta hai.',
        'इन नीतियों के उल्लंघन से चेतावनी, अस्थायी निलंबन, या प्लेटफ़ॉर्म से '
            'स्थायी निष्कासन हो सकता है।',
      );

  // —— Cancellation & Refund Policy ——
  String get helpCancellationTitle => _t(
        'Cancellation & Refund Policy',
        'Cancellation & Refund Policy',
        'रद्दीकरण और वापसी नीति',
      );
  String get helpCancellationOrderHeading =>
      _t('Order Cancellation', 'Order Cancellation', 'ऑर्डर रद्दीकरण');
  String get helpCancellationOrder1 => _t(
        'Vendors may cancel orders only when products are unavailable or under exceptional circumstances.',
        'Vendors orders sirf tab cancel kar sakte hain jab products unavailable hain ya exceptional circumstances hain.',
        'विक्रेता ऑर्डर केवल तभी रद्द कर सकते हैं जब उत्पाद अनुपलब्ध हों या '
            'असाधारण परिस्थितियाँ हों।',
      );
  String get helpCancellationOrder2 => _t(
        "Customers may cancel orders according to Lane Cart's cancellation policy before order processing.",
        'Order processing se pehle customers Lane Cart ki cancellation policy ke hisaab se order cancel kar sakte hain.',
        'ग्राहक ऑर्डर प्रोसेसिंग से पहले लेन कार्ट की रद्दीकरण नीति के अनुसार '
            'ऑर्डर रद्द कर सकते हैं।',
      );
  String get helpCancellationRefundsHeading =>
      _t('Refunds', 'Refunds', 'रिफ़ंड');
  String get helpCancellationRefunds1 => _t(
        "Refunds, if applicable, will be processed according to the platform's refund guidelines.",
        'Agar applicable ho, refunds platform ki refund guidelines ke hisaab se process honge.',
        'यदि लागू हो, रिफ़ंड प्लेटफ़ॉर्म के रिफ़ंड दिशानिर्देशों के अनुसार '
            'प्रोसेस किए जाएँगे।',
      );
  String get helpCancellationRefunds2 => _t(
        'Vendors must cooperate during refund verification.',
        'Refund verification ke time vendors ko cooperate karna hoga.',
        'रिफ़ंड सत्यापन के दौरान विक्रेताओं को सहयोग करना होगा।',
      );

  // —— Prohibited Products ——
  String get helpProhibitedTitle =>
      _t('Prohibited Products', 'Prohibited Products', 'प्रतिबंधित उत्पाद');
  String get helpProhibitedIntro => _t(
        'The following items are not permitted on Lane Cart:',
        'Ye items Lane Cart par allowed nahi hain:',
        'निम्नलिखित वस्तुओं की लेन कार्ट पर अनुमति नहीं है:',
      );
  String get helpProhibited1 =>
      _t('Illegal products', 'Illegal products', 'अवैध उत्पाद');
  String get helpProhibited2 =>
      _t('Counterfeit goods', 'Counterfeit goods', 'नकली सामान');
  String get helpProhibited3 =>
      _t('Weapons or ammunition', 'Weapons ya ammunition', 'हथियार या '
          'गोला-बारूद');
  String get helpProhibited4 => _t(
        'Tobacco or prohibited substances',
        'Tobacco ya prohibited substances',
        'तंबाकू या प्रतिबंधित पदार्थ',
      );
  String get helpProhibited5 =>
      _t('Narcotics', 'Narcotics', 'मादक पदार्थ');
  String get helpProhibited6 =>
      _t('Stolen goods', 'Stolen goods', 'चोरी का सामान');
  String get helpProhibited7 => _t(
        'Adult or offensive content',
        'Adult ya offensive content',
        'वयस्क या आपत्तिजनक सामग्री',
      );
  String get helpProhibited8 => _t(
        'Any product prohibited by applicable law',
        'Applicable law ke tahat prohibited koi bhi product',
        'लागू कानून द्वारा प्रतिबंधित कोई भी उत्पाद',
      );
  String get helpProhibitedOutro => _t(
        'Listings violating these rules may be removed immediately.',
        'In rules ka violation karne wali listings turant remove ho sakti hain.',
        'इन नियमों का उल्लंघन करने वाली लिस्टिंग तुरंत हटाई जा सकती हैं।',
      );

  // —— Community Guidelines ——
  String get helpCommunityTitle =>
      _t('Community Guidelines', 'Community Guidelines', 'सामुदायिक '
          'दिशानिर्देश');
  String get helpCommunityIntro => _t(
        'All vendors are expected to:',
        'Sabhi vendors se ye expect kiya jaata hai:',
        'सभी विक्रेताओं से यह अपेक्षा की जाती है:',
      );
  String get helpCommunity1 => _t(
        'Treat customers respectfully.',
        'Customers ke saath respect se behave karo.',
        'ग्राहकों के साथ सम्मानपूर्वक व्यवहार करें।',
      );
  String get helpCommunity2 => _t(
        'Avoid abusive language.',
        'Abusive language use na karo.',
        'अपशब्दों के इस्तेमाल से बचें।',
      );
  String get helpCommunity3 => _t(
        'Maintain honest business practices.',
        'Honest business practices maintain karo.',
        'ईमानदार व्यावसायिक प्रथाएँ बनाए रखें।',
      );
  String get helpCommunity4 => _t(
        'Follow applicable laws and regulations.',
        'Applicable laws aur regulations follow karo.',
        'लागू कानूनों और नियमों का पालन करें।',
      );
  String get helpCommunity5 => _t(
        'Respect intellectual property rights.',
        'Intellectual property rights respect karo.',
        'बौद्धिक संपदा अधिकारों का सम्मान करें।',
      );

  // —— FAQ ——
  String get helpFaqRegisterQ =>
      _t('How do I register my shop?', 'Apni shop kaise register karein?', 'मैं अपनी दुकान कैसे पंजीकृत करूँ?');
  String get helpFaqRegisterA => _t(
        'Complete the registration process, submit the required business information, and wait for approval if verification is required.',
        'Registration process complete karo, zaroori business information submit karo, aur agar verification zaroori hai to approval ka wait karo.',
        'पंजीकरण प्रक्रिया पूरी करें, आवश्यक व्यवसाय जानकारी जमा करें, और यदि '
            'सत्यापन आवश्यक हो तो अनुमोदन की प्रतीक्षा करें।',
      );
  String get helpFaqAddProductsQ =>
      _t('How do I add products?', 'Products kaise add karein?', 'मैं उत्पाद कैसे जोड़ूँ?');
  String get helpFaqAddProductsA => _t(
        'Navigate to the Products section and use the Add Product option to upload product details and images.',
        'Products section mein jao aur Add Product option se product details aur images upload karo.',
        'उत्पाद अनुभाग में जाएँ और उत्पाद विवरण व चित्र अपलोड करने के लिए '
            '"उत्पाद जोड़ें" विकल्प का उपयोग करें।',
      );
  String get helpFaqNewOrdersQ =>
      _t('When will I receive new orders?', 'Naye orders kab milenge?', 'मुझे नए ऑर्डर कब मिलेंगे?');
  String get helpFaqNewOrdersA => _t(
        'Orders appear automatically in the Orders section once customers place them.',
        'Customer order place karte hi orders automatically Orders section mein dikh jayenge.',
        'ग्राहकों के ऑर्डर देने पर वे अपने आप ऑर्डर अनुभाग में दिखने लगते हैं।',
      );
  String get helpFaqEditProductsQ =>
      _t('Can I edit my products?', 'Kya main apne products edit kar sakta hoon?', 'क्या मैं अपने उत्पाद संपादित कर सकता हूँ?');
  String get helpFaqEditProductsA => _t(
        'Yes. Vendors can update product information, pricing, stock, and images at any time.',
        'Haan. Vendors kabhi bhi product information, pricing, stock aur images update kar sakte hain.',
        'हाँ। विक्रेता कभी भी उत्पाद जानकारी, कीमत, स्टॉक और चित्र अपडेट कर '
            'सकते हैं।',
      );
  String get helpFaqDeleteProductsQ =>
      _t('Can I delete products?', 'Kya main products delete kar sakta hoon?', 'क्या मैं उत्पाद हटा सकता हूँ?');
  String get helpFaqDeleteProductsA => _t(
        'Yes. Products can be removed from your catalog whenever required.',
        'Haan. Jab zaroorat ho tab products aapke catalog se remove kiye ja sakte hain.',
        'हाँ। आवश्यकता होने पर उत्पादों को आपके कैटलॉग से हटाया जा सकता है।',
      );
  String get helpFaqSuspendedQ =>
      _t('Why was my account suspended?', 'Mera account kyun suspend hua?', 'मेरा खाता क्यों निलंबित किया गया?');
  String get helpFaqSuspendedA => _t(
        'Accounts may be suspended due to repeated policy violations, fraudulent activity, prohibited product listings, or misuse of the platform.',
        'Repeated policy violations, fraudulent activity, prohibited product listings ya platform ke misuse ki wajah se accounts suspend ho sakte hain.',
        'दोहराए गए नीति उल्लंघन, धोखाधड़ी की गतिविधि, प्रतिबंधित उत्पाद '
            'लिस्टिंग, या प्लेटफ़ॉर्म के गलत उपयोग के कारण खाते निलंबित किए जा '
            'सकते हैं।',
      );

  // —— Disclaimer ——
  String get helpDisclaimerTitle =>
      _t('Disclaimer', 'Disclaimer', 'अस्वीकरण');
  String get helpDisclaimerBody => _t(
        'Lane Cart acts as a technology platform connecting vendors with customers. '
            'Product quality, pricing, delivery, and warranty obligations remain the '
            'responsibility of the respective vendor. Lane Cart reserves the right to '
            'modify these policies at any time to improve platform safety and user '
            'experience.',
        'Lane Cart ek technology platform hai jo vendors ko customers se connect karta '
            'hai. Product quality, pricing, delivery aur warranty ki responsibility '
            'respective vendor ki hoti hai. Lane Cart platform safety aur user experience '
            'improve karne ke liye kabhi bhi in policies ko modify karne ka right rakhta '
            'hai.',
        'लेन कार्ट एक तकनीकी प्लेटफ़ॉर्म के रूप में कार्य करता है जो विक्रेताओं को '
            'ग्राहकों से जोड़ता है। उत्पाद की गुणवत्ता, कीमत, डिलीवरी और वारंटी की '
            'ज़िम्मेदारी संबंधित विक्रेता की होती है। लेन कार्ट प्लेटफ़ॉर्म की सुरक्षा '
            'और उपयोगकर्ता अनुभव बेहतर बनाने के लिए किसी भी समय इन नीतियों में बदलाव '
            'करने का अधिकार रखता है।',
      );

  // —— Contact chrome ——
  String get emailSupport =>
      _t('Email Support', 'Email Support', 'ईमेल सहायता');
  String get tapToCopySupportAddress => _t(
        'Tap to copy our support address',
        'Hamara support address copy karne ke liye tap karo',
        'हमारा सहायता पता कॉपी करने के लिए टैप करें',
      );
  String get copyLabel => _t('Copy', 'Copy', 'कॉपी');
  String get businessHours =>
      _t('Business Hours', 'Business Hours', 'व्यवसाय समय');
  String get businessHoursValue => _t(
        'Mon – Sat, 9:00 AM – 6:00 PM',
        'Mon – Sat, 9:00 AM – 6:00 PM',
        'सोम – शनि, सुबह 9:00 – शाम 6:00',
      );
  String get responseTimeLabel =>
      _t('Response Time', 'Response Time', 'प्रतिक्रिया समय');
  String get responseTimeValue => _t(
        'Within 24–48 business hours',
        '24–48 business hours ke andar',
        '24–48 व्यावसायिक घंटों के भीतर',
      );

  // ============================================================
  // C) Add-product form UI chrome
  // ============================================================

  // —— Field labels ——
  String get productTypeLabel =>
      _t('Product Type', 'Product Type', 'उत्पाद प्रकार');
  String get sizeVariantLabel =>
      _t('Size / Variant', 'Size / Variant', 'आकार / प्रकार');
  String get colorLabel => _t('Color', 'Color', 'रंग');
  String get jewelryTypeLabel =>
      _t('Jewelry Type', 'Jewelry Type', 'ज्वेलरी प्रकार');
  String get materialLabel => _t('Material', 'Material', 'सामग्री');
  String get occasionLabel => _t('Occasion', 'Occasion', 'अवसर');
  String get colorFinishLabel =>
      _t('Color / Finish', 'Color / Finish', 'रंग / फिनिश');
  String get itemTypeLabel => _t('Item Type', 'Item Type', 'आइटम प्रकार');
  String get dimensionsLabel =>
      _t('Dimensions', 'Dimensions', 'आयाम');
  String get colorThemeLabel =>
      _t('Color / Theme', 'Color / Theme', 'रंग / थीम');
  String get ageGroupLabel => _t('Age Group', 'Age Group', 'आयु समूह');

  // —— Dropdown placeholder hints ——
  String get selectTypeHint =>
      _t('Select type', 'Type select karo', 'प्रकार चुनें');
  String get selectJewelryTypeHint => _t(
        'Select jewelry type',
        'Jewelry type select karo',
        'ज्वेलरी प्रकार चुनें',
      );
  String get selectOccasionHint =>
      _t('Select occasion', 'Occasion select karo', 'अवसर चुनें');
  String get selectItemTypeHint =>
      _t('Select item type', 'Item type select karo', 'आइटम प्रकार चुनें');
  String get selectMaterialHint =>
      _t('Select material', 'Material select karo', 'सामग्री चुनें');
  String get selectProductTypeHint => _t(
        'Select product type',
        'Product type select karo',
        'उत्पाद प्रकार चुनें',
      );
  String get selectAgeGroupHint =>
      _t('Select age group', 'Age group select karo', 'आयु समूह चुनें');

  // —— Text field example hints ——
  String get sizeVariantExampleHint => _t(
        'e.g. L, M, Free Size, Set of 2',
        'jaise L, M, Free Size, Set of 2',
        'जैसे L, M, फ्री साइज़, सेट ऑफ़ 2',
      );
  String get colorExampleHint => _t(
        'e.g. White, Saffron, Multicolor',
        'jaise White, Saffron, Multicolor',
        'जैसे सफ़ेद, केसरिया, मल्टीकलर',
      );
  String get jewelryMaterialExampleHint => _t(
        'e.g. Brass, Alloy, Beads, Kundan',
        'jaise Brass, Alloy, Beads, Kundan',
        'जैसे पीतल, एलॉय, बीड्स, कुंदन',
      );
  String get colorFinishExampleHint => _t(
        'e.g. Antique Gold, Silver, Multicolor',
        'jaise Antique Gold, Silver, Multicolor',
        'जैसे एंटीक गोल्ड, सिल्वर, मल्टीकलर',
      );
  String get decorDimensionsExampleHint => _t(
        'e.g. 12 x 8 inch, 6 inch height',
        'jaise 12 x 8 inch, 6 inch height',
        'जैसे 12 x 8 इंच, 6 इंच ऊँचाई',
      );
  String get colorThemeExampleHint => _t(
        'e.g. Gold & Brown, Floral, Traditional',
        'jaise Gold & Brown, Floral, Traditional',
        'जैसे गोल्ड और ब्राउन, फ्लोरल, ट्रेडिशनल',
      );
  String get toyMaterialExampleHint => _t(
        'e.g. Plastic, Wood, Fabric, Mixed',
        'jaise Plastic, Wood, Fabric, Mixed',
        'जैसे प्लास्टिक, लकड़ी, फैब्रिक, मिक्स्ड',
      );
  String get stockExampleHint => _t('e.g. 12', 'jaise 12', 'जैसे 12');

  // —— Hero subtitles (4 profiles) ——
  String get apparelHeroSubtitle => _t(
        'Add apparel details — size, type and color for your clothing inventory.',
        'Apparel details add karo — size, type aur color apni clothing inventory ke liye.',
        'परिधान विवरण जोड़ें — अपनी कपड़ों की इन्वेंटरी के लिए आकार, प्रकार '
            'और रंग।',
      );
  String get jewelryHeroSubtitle => _t(
        'Add jewelry details — type, material and occasion for your accessories.',
        'Jewelry details add karo — type, material aur occasion apne accessories ke liye.',
        'ज्वेलरी विवरण जोड़ें — अपनी एक्सेसरीज़ के लिए प्रकार, सामग्री और अवसर।',
      );
  String get decorativeHeroSubtitle => _t(
        'Add decor details — item type, material and dimensions for your shop.',
        'Decor details add karo — item type, material aur dimensions apni shop ke liye.',
        'सजावट विवरण जोड़ें — अपनी दुकान के लिए आइटम प्रकार, सामग्री और आयाम।',
      );
  String get toysGiftsHeroSubtitle => _t(
        'Add toy or gift details — age group and occasion for your products.',
        'Toy ya gift details add karo — age group aur occasion apne products ke liye.',
        'खिलौना या गिफ़्ट विवरण जोड़ें — अपने उत्पादों के लिए आयु समूह और अवसर।',
      );

  // —— Name hints (4 profiles) ——
  String get apparelNameHint => _t(
        'e.g. White Chikan Kurta',
        'jaise White Chikan Kurta',
        'जैसे व्हाइट चिकन कुर्ता',
      );
  String get jewelryNameHint => _t(
        'e.g. Kundan Choker Necklace Set',
        'jaise Kundan Choker Necklace Set',
        'जैसे कुंदन चोकर नेकलेस सेट',
      );
  String get decorativeNameHint => _t(
        'e.g. Brass Peacock Wall Hanging',
        'jaise Brass Peacock Wall Hanging',
        'जैसे ब्रास पीकॉक वॉल हैंगिंग',
      );
  String get toysGiftsNameHint => _t(
        'e.g. Wooden Puzzle Gift Set',
        'jaise Wooden Puzzle Gift Set',
        'जैसे वुडन पज़ल गिफ़्ट सेट',
      );

  // —— Description hints (4 profiles) ——
  String get apparelDescriptionHint => _t(
        'Describe fabric, embroidery work and key highlights',
        'Fabric, embroidery work aur key highlights describe karo',
        'फ़ैब्रिक, कढ़ाई का काम और मुख्य विशेषताएँ बताएँ',
      );
  String get jewelryDescriptionHint => _t(
        'Describe design, finish, weight and styling tips',
        'Design, finish, weight aur styling tips describe karo',
        'डिज़ाइन, फिनिश, वज़न और स्टाइलिंग टिप्स बताएँ',
      );
  String get decorativeDescriptionHint => _t(
        'Describe craftsmanship, placement and key features',
        'Craftsmanship, placement aur key features describe karo',
        'शिल्पकला, स्थान और मुख्य विशेषताएँ बताएँ',
      );
  String get toysGiftsDescriptionHint => _t(
        'Describe contents, packaging and who it is best for',
        'Contents, packaging aur ye kiske liye best hai describe karo',
        'सामग्री, पैकेजिंग और यह किसके लिए सबसे उपयुक्त है बताएँ',
      );

  // —— Section titles (4 profiles) ——
  String get apparelDetailsTitle =>
      _t('Apparel Details', 'Apparel Details', 'परिधान विवरण');
  String get jewelryDetailsTitle =>
      _t('Jewelry Details', 'Jewelry Details', 'ज्वेलरी विवरण');
  String get decorDetailsTitle =>
      _t('Decor Details', 'Decor Details', 'सजावट विवरण');
  String get toyGiftDetailsTitle =>
      _t('Toy & Gift Details', 'Toy & Gift Details', 'खिलौना और गिफ़्ट विवरण');

  // —— Snack / status messages ——
  String get couldNotCreateCategory => _t(
        'Could not create category. Please try again.',
        'Category create nahi hui. Phir try karo.',
        'श्रेणी नहीं बन सकी। कृपया फिर कोशिश करें।',
      );
  String get failedUpdateProductRetry => _t(
        'Failed to update product. Please try again.',
        'Product update nahi hua. Phir try karo.',
        'उत्पाद अपडेट नहीं हो सका। कृपया फिर कोशिश करें।',
      );
  String get failedAddProductRetry => _t(
        'Failed to add product. Please try again.',
        'Product add nahi hua. Phir try karo.',
        'उत्पाद जोड़ा नहीं जा सका। कृपया फिर कोशिश करें।',
      );
  String photosOptionalUpTo(int maxPhotos) => _t(
        'Photos optional — up to $maxPhotos photos',
        'Photos optional hain — upto $maxPhotos photos',
        'फ़ोटो वैकल्पिक हैं — अधिकतम $maxPhotos फ़ोटो',
      );
  String categoryCreatedMessage(String name) => _t(
        'Category "$name" created',
        'Category "$name" ban gayi',
        'श्रेणी "$name" बन गई',
      );
  String maxPhotosAllowedMessage(int maxPhotos) => _t(
        'Maximum $maxPhotos photos allowed',
        'Maximum $maxPhotos photos allowed hain',
        'अधिकतम $maxPhotos फ़ोटो की अनुमति है',
      );
  String maxPhotosUploadMessage(int maxPhotos) => _t(
        'You can upload maximum $maxPhotos photos',
        'Aap maximum $maxPhotos photos upload kar sakte ho',
        'आप अधिकतम $maxPhotos फ़ोटो अपलोड कर सकते हैं',
      );
  String photosAddedCount(int total, int max) => _t(
        '$total / $max photos added',
        '$total / $max photos add hui',
        '$total / $max फ़ोटो जोड़ी गईं',
      );
  String photoLabel(int index) =>
      _t('Photo $index', 'Photo $index', 'फ़ोटो $index');
  String planAllowsTotalProducts(String planLabel, int max) => _t(
        '$planLabel plan allows only $max total products.',
        '$planLabel plan mein sirf $max total products allowed hain.',
        '$planLabel प्लान में केवल $max कुल उत्पादों की अनुमति है।',
      );
  String planAllowsCategoryProducts(String planLabel, int max) => _t(
        '$planLabel plan allows only $max products in one category.',
        '$planLabel plan mein ek category mein sirf $max products allowed hain.',
        '$planLabel प्लान में एक श्रेणी में केवल $max उत्पादों की अनुमति है।',
      );
  String planUsageTotal(String planLabel, int total, int max) => _t(
        '$planLabel plan: $total / $max total products used',
        '$planLabel plan: $total / $max total products use ho chuke',
        '$planLabel प्लान: $total / $max कुल उत्पाद उपयोग में',
      );
  String planUsageCategoryMax(String planLabel, int max) => _t(
        '$planLabel plan allows max $max products in one category',
        '$planLabel plan mein ek category mein max $max products allowed hain',
        '$planLabel प्लान में एक श्रेणी में अधिकतम $max उत्पाद',
      );
  String planUsageCategoryCount(
    String planLabel,
    int used,
    int max,
    String category,
  ) =>
      _t(
        '$planLabel plan: $used / $max products in $category',
        '$planLabel plan: $used / $max products $category mein',
        '$planLabel प्लान: $category में $used / $max उत्पाद',
      );

  // ============================================================
  // D) Misc
  // ============================================================

  String get catalogLimitExceeded => _t(
        'Catalog limit exceeded',
        'Catalog limit cross ho gayi',
        'कैटलॉग सीमा पार',
      );
  String removeExcessProducts(int count) => count == 1
      ? _t(
          'Remove 1 extra product to continue',
          '1 extra product hatao aage badhne ke liye',
          'जारी रखने के लिए 1 अतिरिक्त उत्पाद हटाएँ',
        )
      : _t(
          'Remove $count extra products to continue',
          '$count extra products hatao aage badhne ke liye',
          'जारी रखने के लिए $count अतिरिक्त उत्पाद हटाएँ',
        );
  String productAddedToInventory(String name) => _t(
        '$name added to your inventory',
        '$name aapki inventory mein add ho gaya',
        '$name आपकी इन्वेंटरी में जोड़ा गया',
      );
  String get craftedWithCare => _t(
        'Crafted with care and listed in your Lane Cart shop inventory.',
        'Care se banaya gaya aur aapki Lane Cart shop inventory mein listed hai.',
        'सावधानी से तैयार किया गया और आपकी लेन कार्ट दुकान इन्वेंटरी में '
            'सूचीबद्ध है।',
      );
  String get registrationReceived => _t(
        'Your shop registration has been received.',
        'Aapki shop registration receive ho gayi hai.',
        'आपका दुकान पंजीकरण प्राप्त हो गया है।',
      );
  String get appVersionLabel => _t(
        'Lane Cart Business v2.4.0',
        'Lane Cart Business v2.4.0',
        'लेन कार्ट बिज़नेस v2.4.0',
      );

  /// Localized 3-letter month abbreviations, Jan–Dec (index 0–11).
  List<String> get monthAbbreviations => language == AppLanguage.hindi
      ? const [
          'जन',
          'फ़र',
          'मार्च',
          'अप्रै',
          'मई',
          'जून',
          'जुल',
          'अग',
          'सित',
          'अक्टू',
          'नव',
          'दिस',
        ]
      : const [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];

  // —— Vendor billing time phrases ——
  String get afterCurrentPlanExpires => _t(
        'after your current plan expires',
        'aapka current plan expire hone ke baad',
        'आपका मौजूदा प्लान समाप्त होने के बाद',
      );
  String get in1Day => _t('in 1 day', '1 din mein', '1 दिन में');
  String inNDays(int days) =>
      _t('in $days days', '$days din mein', '$days दिन में');
  String get now => _t('now', 'abhi', 'अभी');

  String get utrHintExample =>
      _t('e.g. 123456789012', 'jaise 123456789012', 'जैसे 123456789012');

  String localizedPlanLabel(String planLabel) {
    final key = planLabel.trim().toLowerCase();
    if (key == 'basic') return basicPlan;
    if (key == 'standard') return standardPlan;
    if (key == 'gold') return goldPlan;
    return planLabel;
  }

  String get periodAm => _t('AM', 'AM', 'पूर्वाह्न');
  String get periodPm => _t('PM', 'PM', 'अपराह्न');
  String get fallbackItemName => _t('Item', 'Item', 'आइटम');
  String get fallbackProductName =>
      _t('Product', 'Product', 'उत्पाद');
  String get fallbackCustomerName =>
      _t('Customer', 'Customer', 'ग्राहक');

  /// Localize a product-details token (stored English key → display label).
  String detailsToken(String value) => catalogOptionLabel(value);

  // —— Catalog compliance issue summaries ——
  String removeExcessProductsAllowed(int excess, int current, int allowed) =>
      _t(
        'Remove $excess product(s) — $current/$allowed allowed',
        '$excess product(s) hatao — $current/$allowed allowed',
        '$excess उत्पाद हटाएँ — $current/$allowed अनुमत',
      );
  String removeExcessCategoriesAllowed(int excess, int current, int allowed) =>
      excess == 1
          ? _t(
              'Remove $excess category — $current/$allowed allowed',
              '$excess category hatao — $current/$allowed allowed',
              '$excess श्रेणी हटाएँ — $current/$allowed अनुमत',
            )
          : _t(
              'Remove $excess categories — $current/$allowed allowed',
              '$excess categories hatao — $current/$allowed allowed',
              '$excess श्रेणियाँ हटाएँ — $current/$allowed अनुमत',
            );
  String removeExcessFromCategory(
    int excess,
    String categoryName,
    int current,
    int allowed,
  ) =>
      _t(
        'Remove $excess from "$categoryName" — $current/$allowed per category',
        '"$categoryName" se $excess hatao — $current/$allowed per category',
        '"$categoryName" से $excess हटाएँ — प्रति श्रेणी $current/$allowed',
      );

  String catalogExceedsPlanRemoveFirst(String planLabel) => _t(
        'Your catalog exceeds $planLabel plan limits. Remove extra items first.',
        'Catalog $planLabel plan limit se zyada hai. Pehle extra items hatao.',
        'कैटलॉग $planLabel प्लान सीमा से अधिक है। पहले अतिरिक्त आइटम हटाएँ।',
      );
  String planAllowsOnlyTotal(String planLabel, int max) => _t(
        '$planLabel plan allows only $max total products.',
        '$planLabel plan mein sirf $max total products allowed hain.',
        '$planLabel प्लान में केवल $max कुल उत्पाद अनुमत हैं।',
      );
  String planTotalProductsLine(String planLabel, int count, int max) => _t(
        '$planLabel plan: $count / $max total products',
        '$planLabel plan: $count / $max total products',
        '$planLabel प्लान: $count / $max कुल उत्पाद',
      );
  String planMaxPerCategoryLine(String planLabel, int max) => _t(
        '$planLabel plan: max $max products per category',
        '$planLabel plan: har category mein max $max products',
        '$planLabel प्लान: प्रति श्रेणी अधिकतम $max उत्पाद',
      );

  String listedToOffer(num listed, num offer, String diffSuffix) => _t(
        'Listed ₹$listed  →  Offer ₹$offer$diffSuffix',
        'Listed ₹$listed  →  Offer ₹$offer$diffSuffix',
        'सूची ₹$listed  →  ऑफ़र ₹$offer$diffSuffix',
      );
  String qtyMarket(int qty, String market) =>
      _t('Qty $qty · $market', 'Qty $qty · $market', 'मात्रा $qty · $market');

  /// Display label for API/canonical English option values (value unchanged).
  String catalogOptionLabel(String value) {
    final mapped = _catalogOptionLabels[value];
    if (mapped == null) return value;
    return _t(mapped.$1, mapped.$2, mapped.$3);
  }

  static const Map<String, (String, String, String)> _catalogOptionLabels = {
    // Shop business categories
    'Chikan & Embroidery': (
      'Chikan & Embroidery',
      'Chikan & Embroidery',
      'चिकन और कढ़ाई',
    ),
    "Women's Clothing": (
      "Women's Clothing",
      "Women's Clothing",
      'महिला वस्त्र',
    ),
    'Artificial Jewelry & Accessories': (
      'Artificial Jewelry & Accessories',
      'Artificial Jewelry & Accessories',
      'कृत्रिम आभूषण और एक्सेसरीज़',
    ),
    'Decorative Items': (
      'Decorative Items',
      'Decorative Items',
      'सजावटी वस्तुएँ',
    ),
    'Toys & Gift Shop': (
      'Toys & Gift Shop',
      'Toys & Gift Shop',
      'खिलौने और उपहार की दुकान',
    ),
    // Default inventory categories
    'Kurtas': ('Kurtas', 'Kurtas', 'कुर्ते'),
    'Sarees': ('Sarees', 'Sarees', 'साड़ियाँ'),
    'Suits': ('Suits', 'Suits', 'सूट'),
    'Dupattas': ('Dupattas', 'Dupattas', 'दुपट्टे'),
    'Fabrics': ('Fabrics', 'Fabrics', 'कपड़े'),
    'Others': ('Others', 'Others', 'अन्य'),
    'Necklaces': ('Necklaces', 'Necklaces', 'हार'),
    'Earrings': ('Earrings', 'Earrings', 'कान की बालियाँ'),
    'Bangles': ('Bangles', 'Bangles', 'चूड़ियाँ'),
    'Rings': ('Rings', 'Rings', 'अंगूठियाँ'),
    'Jewelry Sets': ('Jewelry Sets', 'Jewelry Sets', 'ज्वेलरी सेट'),
    'Wall Decor': ('Wall Decor', 'Wall Decor', 'दीवार सजावट'),
    'Showpieces': ('Showpieces', 'Showpieces', 'शोपीस'),
    'Lamps': ('Lamps', 'Lamps', 'लैंप'),
    'Vases': ('Vases', 'Vases', 'फूलदान'),
    'Festive Decor': ('Festive Decor', 'Festive Decor', 'त्योहारी सजावट'),
    'Toys': ('Toys', 'Toys', 'खिलौने'),
    'Games': ('Games', 'Games', 'खेल'),
    'Gift Hampers': ('Gift Hampers', 'Gift Hampers', 'गिफ्ट हैम्पर'),
    'Souvenirs': ('Souvenirs', 'Souvenirs', 'स्मृति चिन्ह'),
    'Return Gifts': ('Return Gifts', 'Return Gifts', 'रिटर्न गिफ्ट'),
    // Apparel / jewelry / decor / toy option values
    'Mens': ('Mens', 'Mens', 'पुरुष'),
    'Womens': ('Womens', 'Womens', 'महिला'),
    'Kids': ('Kids', 'Kids', 'बच्चे'),
    'Unisex': ('Unisex', 'Unisex', 'यूनिसेक्स'),
    'Necklace': ('Necklace', 'Necklace', 'हार'),
    'Jewelry Set': ('Jewelry Set', 'Jewelry Set', 'ज्वेलरी सेट'),
    'Other': ('Other', 'Other', 'अन्य'),
    'Daily Wear': ('Daily Wear', 'Daily Wear', 'रोज़मर्रा'),
    'Festive': ('Festive', 'Festive', 'त्योहारी'),
    'Wedding': ('Wedding', 'Wedding', 'शादी'),
    'Party': ('Party', 'Party', 'पार्टी'),
    'Wall Art': ('Wall Art', 'Wall Art', 'दीवार कला'),
    'Showpiece': ('Showpiece', 'Showpiece', 'शोपीस'),
    'Lamp': ('Lamp', 'Lamp', 'लैंप'),
    'Vase': ('Vase', 'Vase', 'फूलदान'),
    'Wood': ('Wood', 'Wood', 'लकड़ी'),
    'Metal': ('Metal', 'Metal', 'धातु'),
    'Ceramic': ('Ceramic', 'Ceramic', 'सिरेमिक'),
    'Fabric': ('Fabric', 'Fabric', 'कपड़ा'),
    'Mixed': ('Mixed', 'Mixed', 'मिश्रित'),
    'Toy': ('Toy', 'Toy', 'खिलौना'),
    'Game': ('Game', 'Game', 'खेल'),
    'Gift Hamper': ('Gift Hamper', 'Gift Hamper', 'गिफ्ट हैम्पर'),
    'Souvenir': ('Souvenir', 'Souvenir', 'स्मृति चिन्ह'),
    'Return Gift': ('Return Gift', 'Return Gift', 'रिटर्न गिफ्ट'),
    '0-3 years': ('0-3 years', '0-3 years', '0-3 वर्ष'),
    '3-6 years': ('3-6 years', '3-6 years', '3-6 वर्ष'),
    '6-12 years': ('6-12 years', '6-12 years', '6-12 वर्ष'),
    '12+ years': ('12+ years', '12+ years', '12+ वर्ष'),
    'All Ages': ('All Ages', 'All Ages', 'सभी आयु'),
    'Birthday': ('Birthday', 'Birthday', 'जन्मदिन'),
    'Festival': ('Festival', 'Festival', 'त्योहार'),
    'General': ('General', 'General', 'सामान्य'),
    'Standard': ('Standard', 'Standard', 'स्टैंडर्ड'),
    'OS': ('OS', 'OS', 'OS'),
    'Jewelry': ('Jewelry', 'Jewelry', 'ज्वेलरी'),
    'Decor': ('Decor', 'Decor', 'डेकोर'),
    'Classic': ('Classic', 'Classic', 'क्लासिक'),
    'Gift': ('Gift', 'Gift', 'गिफ्ट'),
  };
}
