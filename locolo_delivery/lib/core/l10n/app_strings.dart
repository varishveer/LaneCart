import 'app_language.dart';

/// Central UI copy for the delivery partner app: Hindi, Hinglish, English.
class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  String _t(String hi, String hinglish, String en) => switch (language) {
        AppLanguage.hindi => hi,
        AppLanguage.hinglish => hinglish,
        AppLanguage.english => en,
      };

  // —— Language ——
  String get chooseLanguage =>
      _t('अपनी भाषा चुनें', 'Apni language choose karo', 'Choose your language');
  String get chooseLanguageSubtitle => _t(
        'आप इसे कभी भी प्रोफ़ाइल से बदल सकते हैं',
        'Ye baad mein Profile se change kar sakte ho',
        'You can change this anytime from Profile',
      );
  String get continueLabel => _t('जारी रखें', 'Continue', 'Continue');
  String get appLanguage =>
      _t('ऐप की भाषा', 'App language', 'App language');
  String get saveLanguage =>
      _t('भाषा सेव करें', 'Language save karo', 'Save language');
  String get languageSaved =>
      _t('भाषा सेव हो गई', 'Language save ho gayi', 'Language saved');
  String get languageNote => _t(
        'ऐप में इस्तेमाल करने के लिए भाषा चुनें।',
        'App mein use karne ke liye language choose karo.',
        'Choose the language you want to use in the app.',
      );

  // —— Common ——
  String get cancel => _t('रद्द करें', 'Cancel', 'Cancel');
  String get save => _t('सेव करें', 'Save', 'Save');
  String get saving => _t('सेव हो रहा है…', 'Saving…', 'Saving…');
  String get retry => _t('फिर कोशिश करें', 'Retry', 'Retry');
  String get ok => _t('ठीक है', 'OK', 'OK');
  String get yes => _t('हाँ', 'Haan', 'Yes');
  String get no => _t('नहीं', 'Nahi', 'No');
  String get loading => _t('लोड हो रहा है…', 'Loading…', 'Loading…');
  String get back => _t('वापस', 'Back', 'Back');
  String get edit => _t('एडिट', 'Edit', 'Edit');
  String get remove => _t('हटाएँ', 'Remove', 'Remove');
  String get replace => _t('बदलें', 'Replace', 'Replace');
  String get somethingWrong => _t(
        'कुछ गलत हो गया। कृपया फिर कोशिश करें।',
        'Kuch galat ho gaya. Phir try karo.',
        'Something went wrong. Please try again.',
      );
  String get refresh => _t('रिफ़्रेश', 'Refresh', 'Refresh');
  String get viewDetails =>
      _t('विवरण देखें', 'Details dekho', 'View details');
  String get accept => _t('स्वीकार करें', 'Accept', 'Accept');
  String get reject => _t('अस्वीकार करें', 'Reject', 'Reject');

  // —— Nav ——
  String get navHome => _t('होम', 'Home', 'Home');
  String get navCollections =>
      _t('कलेक्शन', 'Collections', 'Collections');
  String get navOrders => _t('ऑर्डर', 'Orders', 'Orders');
  String get navProfile => _t('प्रोफ़ाइल', 'Profile', 'Profile');

  // —— Auth / Login ——
  String get login => _t('लॉगिन', 'Login', 'Login');
  String get loggingIn =>
      _t('लॉगिन हो रहा है…', 'Logging in…', 'Logging in...');
  String loginToContinue(String brand) => _t(
        '$brand के साथ डिलीवरी जारी रखने के लिए लॉगिन करें',
        '$brand ke saath delivery continue karne ke liye login karo',
        'Login to continue delivering with $brand',
      );
  String get phoneNumber =>
      _t('फ़ोन नंबर', 'Phone number', 'Phone number');
  String get phoneHint => _t(
        '10 अंकों का मोबाइल नंबर',
        '10-digit mobile number',
        '10-digit mobile number',
      );
  String get password => _t('पासवर्ड', 'Password', 'Password');
  String get enterPassword =>
      _t('पासवर्ड दर्ज करें', 'Password daalo', 'Enter password');
  String get forgotPassword =>
      _t('पासवर्ड भूल गए?', 'Password bhool gaye?', 'Forgot password?');
  String get dontHaveAccount => _t(
        'खाता नहीं है?',
        'Account nahi hai?',
        "Don't have an account?",
      );
  String get registerAsPartner => _t(
        'डिलीवरी पार्टनर के रूप में रजिस्टर करें',
        'Delivery partner ke roop mein register karo',
        'Register as delivery partner',
      );
  String get requestPasswordReset => _t(
        'पासवर्ड रीसेट का अनुरोध?',
        'Password reset request?',
        'Request password reset?',
      );
  String passwordResetConfirm(String phone) => _t(
        '+91 $phone के लिए अनुरोध Lane Cart एडमिन को जाएगा। एडमिन नया पासवर्ड सेट करके आपको बताएगा।',
        '+91 $phone ke liye request Lane Cart admin ko jayegi. Admin naya password set karke aapko batayega.',
        'A request will be sent to Lane Cart admin for +91 $phone. Admin will set a new password and inform you manually (call / WhatsApp).',
      );
  String get sendRequest =>
      _t('अनुरोध भेजें', 'Request bhejo', 'Send request');
  String get enterPhoneFirst => _t(
        'पहले अपना 10 अंकों का फ़ोन नंबर दर्ज करें',
        'Pehle apna 10-digit phone number daalo',
        'Enter your 10-digit phone number first',
      );

  // —— Register ——
  String get registerTitle =>
      _t('पार्टनर रजिस्ट्रेशन', 'Partner registration', 'Partner registration');
  String get registerSubtitle => _t(
        'अपनी व्यक्तिगत, वाहन, बैंक, UPI ID और UPI QR भरें। सबमिट के बाद लॉगिन पासवर्ड मिलेगा।',
        'Apni personal, vehicle, bank, UPI ID aur UPI QR bharein. Submit ke baad login password milega.',
        'Fill your personal, vehicle, bank, UPI ID and UPI QR. After submit you will receive a password to login.',
      );
  String get submitRegistration =>
      _t('रजिस्ट्रेशन सबमिट करें', 'Registration submit karo', 'Submit registration');
  String get creatingAccount =>
      _t('खाता बन रहा है…', 'Account ban raha hai…', 'Creating account...');
  String get personalDetails =>
      _t('व्यक्तिगत विवरण', 'Personal details', 'Personal details');
  String get vehicleDetails =>
      _t('वाहन विवरण', 'Vehicle details', 'Vehicle details');
  String get bankAndUpi =>
      _t('बैंक और UPI पेआउट', 'Bank & UPI payouts', 'Bank & UPI payouts');
  String get fullName => _t('पूरा नाम *', 'Full name *', 'Full name *');
  String get email => _t('ईमेल *', 'Email *', 'Email *');
  String get city => _t('शहर *', 'City *', 'City *');
  String get aadhaar => _t('आधार', 'Aadhaar', 'Aadhaar');
  String get pan => _t('PAN', 'PAN', 'PAN');
  String get accountHolder =>
      _t('खाताधारक *', 'Account holder *', 'Account holder *');
  String get bank => _t('बैंक *', 'Bank *', 'Bank *');
  String get accountNo =>
      _t('खाता संख्या *', 'Account no. *', 'Account no. *');
  String get ifsc => _t('IFSC *', 'IFSC *', 'IFSC *');
  String get upiIdRequired => _t('UPI ID *', 'UPI ID *', 'UPI ID *');
  String get payoutMode =>
      _t('पेआउट मोड', 'Payout mode', 'Payout mode');
  String get upiQrRequired =>
      _t('UPI QR इमेज *', 'UPI QR image *', 'UPI QR image *');
  String get upiQrHint => _t(
        'अपने UPI पेमेंट QR कोड की साफ़ फ़ोटो अपलोड करें।',
        'Apne UPI payment QR code ki clear photo upload karo.',
        'Upload a clear photo of your UPI payment QR code.',
      );
  String get scanUploadQr =>
      _t('QR स्कैन / अपलोड करें', 'QR scan / upload karo', 'Scan / upload QR');
  String get addUpiQr =>
      _t('UPI QR इमेज जोड़ें', 'UPI QR image add karo', 'Add UPI QR image');
  String get addUpiQrHint => _t(
        'जिस QR पर ग्राहक भुगतान करेंगे, उसे स्कैन या अपलोड करें।',
        'Jis QR pe customers pay karenge, use scan ya upload karo.',
        'Scan or upload the QR customers will pay to.',
      );
  String get takePhoto =>
      _t('फ़ोटो लें', 'Photo lo', 'Take photo');
  String get chooseFromGallery =>
      _t('गैलरी से चुनें', 'Gallery se choose karo', 'Choose from gallery');
  String get fillAllRequired => _t(
        'कृपया UPI ID और UPI QR सहित सभी ज़रूरी विवरण भरें',
        'Please UPI ID aur UPI QR ke saath saari required details bharein',
        'Please fill all required details including UPI ID and UPI QR image',
      );
  String get accountCreated =>
      _t('खाता बन गया', 'Account ban gaya', 'Account created');
  String get accountCreatedBody => _t(
        'आपका लॉगिन पासवर्ड जनरेट हो गया है। इसे सुरक्षित रखें। एडमिन अप्रूवल तक ऐप प्रीव्यू मोड में खुलेगा।',
        'Aapka login password generate ho gaya hai. Ise safe rakho. Admin approval tak app preview mode mein khulega.',
        'Your login password has been generated. Save it safely. Until admin approves you, the app opens in preview mode (full UI, no live orders).',
      );

  // —— Home ——
  String get goOnline => _t('ऑनलाइन जाएँ', 'Online jao', 'Go online');
  String get goOffline => _t('ऑफ़लाइन जाएँ', 'Offline jao', 'Go offline');
  String get youAreOnline =>
      _t('आप ऑनलाइन हैं', 'Aap online ho', 'You are online');
  String get youAreOffline =>
      _t('आप ऑफ़लाइन हैं', 'Aap offline ho', 'You are offline');
  String get onlineLabel => _t('ऑनलाइन', 'ONLINE', 'ONLINE');
  String get offlineLabel => _t('ऑफ़लाइन', 'OFFLINE', 'OFFLINE');
  String get onlineHint => _t(
        'नए डिलीवरी अनुरोध आ सकते हैं',
        'Naye delivery requests aa sakte hain',
        'You can receive new delivery requests',
      );
  String get offlineHint => _t(
        'नए ऑर्डर नहीं मिलेंगे जब तक ऑनलाइन न हों',
        'Naye orders nahi milenge jab tak online na ho',
        "You're offline. Go online to receive new orders.",
      );
  String get readyForRequests => _t(
        'डिलीवरी अनुरोध लेने के लिए तैयार',
        'Delivery requests lene ke liye ready',
        'Ready to receive delivery requests',
      );
  String get willNotGetOrders => _t(
        'नए ऑर्डर नहीं मिलेंगे',
        'Naye orders nahi milenge',
        'You will not get new orders',
      );
  String get checkingOrders => _t(
        'नए ऑर्डर जाँच रहे हैं…',
        'Naye orders check ho rahe hain…',
        'Checking for new orders...',
      );
  String get noOpenRequests => _t(
        'अभी कोई खुला डिलीवरी अनुरोध नहीं',
        'Abhi koi open delivery request nahi',
        'No open delivery requests right now',
      );
  String get newOrdersToDeliver => _t(
        'डिलीवर करने के नए ऑर्डर',
        'Deliver karne ke naye orders',
        'New orders to deliver',
      );
  String get activeOrders =>
      _t('सक्रिय ऑर्डर', 'Active orders', 'Active orders');
  String get completedOrders =>
      _t('पूर्ण ऑर्डर', 'Completed orders', 'Completed orders');
  String get noNewOrders => _t(
        'अभी कोई नया ऑर्डर नहीं',
        'Abhi koi naya order nahi',
        'No new orders right now',
      );
  String get goOnlineToSeeOffers => _t(
        'ऑफ़र देखने के लिए ऑनलाइन हों',
        'Offers dekhne ke liye online ho jao',
        'Go online to see new offers',
      );
  String get acceptOrRejectIncoming => _t(
        'आने वाले डिलीवरी अनुरोध स्वीकार या अस्वीकार करें',
        'Aane wale delivery requests accept ya reject karo',
        'Accept or reject incoming delivery requests',
      );
  String get turnOnlineToReceive => _t(
        'ऑर्डर पाने के लिए ऑनलाइन करें',
        'Orders pane ke liye online karo',
        'Turn online to start receiving orders',
      );
  String get newDeliveryRequest => _t(
        'नया डिलीवरी अनुरोध',
        'Naya delivery request',
        'New delivery request',
      );
  String get orderAssigned => _t(
        'ऑर्डर आपको असाइन हो गया',
        'Order aapko assign ho gaya',
        'Order assigned to you',
      );
  String get couldNotAccept => _t(
        'ऑर्डर स्वीकार नहीं हो सका। फिर कोशिश करें।',
        'Order accept nahi ho paya. Phir try karo.',
        'Could not accept order. Try again.',
      );
  String get invalidOrder => _t(
        'अमान्य ऑर्डर — रिफ़्रेश करके फिर कोशिश करें',
        'Invalid order — refresh karke phir try karo',
        'Invalid order — refresh and try again',
      );
  String get previewModeHome => _t(
        'प्रीव्यू मोड — लाइव ऑर्डर एडमिन अप्रूवल के बाद मिलेंगे।',
        'Preview mode — live orders admin approval ke baad milenge.',
        'Preview mode — live orders unlock after admin approval.',
      );

  // —— Orders ——
  String get ordersTitle => _t('ऑर्डर', 'Orders', 'Orders');
  String get history => _t('इतिहास', 'History', 'History');
  String get returnsExchange =>
      _t('रिटर्न और एक्सचेंज', 'Returns & exchange', 'Returns & exchange');
  String get last3Months =>
      _t('पिछले 3 महीने', 'Last 3 months', 'Last 3 months');
  String get noOrderHistory => _t(
        'अभी कोई ऑर्डर इतिहास नहीं',
        'Abhi koi order history nahi',
        'No order history yet',
      );
  String get noReturns => _t(
        'अभी कोई रिटर्न नहीं',
        'Abhi koi returns nahi',
        'No returns yet',
      );
  String get vendor => _t('वेंडर', 'Vendor', 'Vendor');
  String get customer => _t('ग्राहक', 'Customer', 'Customer');

  // —— Earnings / Collections ——
  String get collections =>
      _t('कलेक्शन', 'Collections', 'Collections');
  String get previewModeCollections => _t(
        'प्रीव्यू मोड — कलेक्शन एडमिन अप्रूवल के बाद खुलेंगे।',
        'Preview mode — collections admin approval ke baad khulenge.',
        'Preview mode — collections unlock after admin approval.',
      );
  String get today => _t('आज', 'Aaj', 'Today');
  String get thisWeek => _t('इस हफ़्ते', 'Is hafte', 'This week');
  String get thisMonth => _t('इस महीने', 'Is mahine', 'This month');
  String get lifetime => _t('कुल', 'Lifetime', 'Lifetime');
  String get recentSettlements =>
      _t('हाल के सेटलमेंट', 'Recent settlements', 'Recent settlements');
  String get cash => _t('कैश', 'Cash', 'Cash');
  String get upi => _t('UPI', 'UPI', 'UPI');
  String get collected =>
      _t('एकत्रित', 'Collected', 'Collected');

  // —— Profile ——
  String get profile => _t('प्रोफ़ाइल', 'Profile', 'Profile');
  String get accountSection => _t('खाता', 'ACCOUNT', 'ACCOUNT');
  String get supportSection => _t('सहायता', 'SUPPORT', 'SUPPORT');
  String get sessionSection => _t('सेशन', 'SESSION', 'SESSION');
  String get personalDetailsMenu =>
      _t('व्यक्तिगत विवरण', 'Personal details', 'Personal details');
  String get personalDetailsSub =>
      _t('नाम, फ़ोन, ID', 'Name, phone, ID', 'Name, phone, ID');
  String get vehicleDetailsMenu =>
      _t('वाहन विवरण', 'Vehicle details', 'Vehicle details');
  String get vehicleDetailsSub => _t(
        'बाइक / स्कूटर जानकारी',
        'Bike / scooter info',
        'Bike / scooter info',
      );
  String get bankPayouts =>
      _t('बैंक और पेआउट', 'Bank & payouts', 'Bank & payouts');
  String get bankPayoutsSub => _t(
        'जहाँ भुगतान मिलता है',
        'Jahan payment milta hai',
        'Where you get paid',
      );
  String get changePasswordMenu =>
      _t('पासवर्ड बदलें', 'Password badlo', 'Change password');
  String get changePasswordSub => _t(
        'पुराना पासवर्ड से नया सेट करें',
        'Purana password se naya set karo',
        'Update with your current password',
      );
  String get changePasswordTitle =>
      _t('पासवर्ड बदलें', 'Password badlo', 'Change password');
  String get currentPassword =>
      _t('पुराना पासवर्ड', 'Purana password', 'Current password');
  String get enterCurrentPassword => _t(
        'अपना पुराना पासवर्ड दर्ज करें',
        'Apna purana password daalo',
        'Enter your current password',
      );
  String get newPassword =>
      _t('नया पासवर्ड', 'Naya password', 'New password');
  String get enterNewPassword => _t(
        'नया पासवर्ड दर्ज करें (कम से कम 6 अक्षर)',
        'Naya password daalo (kam se kam 6 characters)',
        'Enter new password (at least 6 characters)',
      );
  String get reEnterNewPassword => _t(
        'नया पासवर्ड दोबारा लिखें',
        'Naya password dobara likho',
        'Re-enter new password',
      );
  String get passwordsMustMatch => _t(
        'नया पासवर्ड और दोबारा वाला बिल्कुल एक जैसा होना चाहिए',
        'Naya password aur dobara wala bilkul ek jaisa hona chahiye',
        'New password and re-enter must match exactly',
      );
  String get passwordTooShort => _t(
        'नया पासवर्ड कम से कम 6 अक्षर का होना चाहिए',
        'Naya password kam se kam 6 characters ka hona chahiye',
        'New password must be at least 6 characters',
      );
  String get passwordSameAsOld => _t(
        'नया पासवर्ड पुराने से अलग होना चाहिए',
        'Naya password purane se alag hona chahiye',
        'New password must be different from the current one',
      );
  String get fillAllPasswordFields => _t(
        'सभी पासवर्ड फ़ील्ड भरें',
        'Saari password fields bharo',
        'Fill all password fields',
      );
  String get passwordChangedSuccess => _t(
        'पासवर्ड बदल गया। अगली बार नए से लॉगिन करें।',
        'Password badal gaya. Agli baar naye se login karo.',
        'Password changed. Use the new password next time you log in.',
      );
  String get saveNewPassword =>
      _t('पासवर्ड सेव करें', 'Password save karo', 'Save password');
  String get helpSupport =>
      _t('मदद और सहायता', 'Help & support', 'Help & support');
  String get helpSupportSub => _t(
        'गाइडलाइन, FAQ और संपर्क',
        'Guidelines, FAQs aur contact',
        'Guidelines, FAQs and contact',
      );
  String aboutBrand(String brand) =>
      _t('$brand के बारे में', 'About $brand', 'About $brand');
  String get logOut => _t('लॉग आउट', 'Log out', 'Log out');
  String get logOutConfirm =>
      _t('लॉग आउट करें?', 'Log out karein?', 'Log out?');
  String get logOutBody => _t(
        'डिलीवरी स्वीकार करने के लिए फिर साइन इन करना होगा।',
        'Delivery accept karne ke liye phir se sign in karna hoga.',
        'You will need to sign in again to accept deliveries.',
      );

  // —— Payment / delivery ——
  String get paymentCollection =>
      _t('पेमेंट कलेक्शन', 'Payment collection', 'Payment collection');
  String get markPicked =>
      _t('पिकअप हो गया', 'Picked up', 'Mark picked up');
  String get markDelivered =>
      _t('डिलीवर करें', 'Deliver', 'Mark delivered');
  String get deliveryProof =>
      _t('डिलीवरी प्रूफ़ फ़ोटो', 'Delivery proof photo', 'Delivery proof photo');
  String get openMaps =>
      _t('मैप्स खोलें', 'Maps kholo', 'Open maps');
  String get onlinePay => _t('ऑनलाइन', 'Online', 'Online');
  String get cashCollectedDone => _t(
        'कैश लिया गया — ऑर्डर पूरा',
        'Cash collect ho gaya — order complete',
        'Cash collected — order complete',
      );
  String get onlinePaidDone => _t(
        'ग्राहक ने ऑनलाइन भुगतान किया — ऑर्डर पूरा',
        'Customer ne online pay kiya — order complete',
        'Customer paid online — order complete',
      );
  String get collectPayment =>
      _t('पेमेंट लें', 'Payment lo', 'Collect payment');
  String get takeDeliveryPhoto => _t(
        'डिलीवरी फ़ोटो लें',
        'Delivery photo lo',
        'Take delivery photo',
      );
  String get retakePhoto =>
      _t('फ़ोटो दोबारा लें', 'Photo dobara lo', 'Retake photo');
  String get openInGoogleMaps => _t(
        'Google Maps में खोलें',
        'Google Maps mein kholo',
        'Open in Google Maps',
      );
  String get pickupPoint =>
      _t('पिकअप पॉइंट', 'Pickup point', 'Pickup point');
  String get dropPoint =>
      _t('ड्रॉप पॉइंट', 'Drop point', 'Drop point');
  String get contactInfo =>
      _t('संपर्क जानकारी', 'Contact info', 'Contact info');
  String get products => _t('प्रोडक्ट', 'Products', 'Products');
  String get priceDetails =>
      _t('क़ीमत विवरण', 'Price details', 'Price details');
  String get allRides => _t('सभी राइड्स', 'All rides', 'All rides');
  String get allRidesSubtitle => _t(
        'पिछले 3 महीनों के पूरे ऑर्डर',
        'Last 3 months ke completed orders',
        'Completed orders from the last 3 months',
      );
  String get cashHeldDue =>
      _t('कैश बकाया', 'Cash held due', 'Cash held due');
  String get paidByLaneCart => _t(
        'Lane Cart ने भुगतान किया',
        'Lane Cart ne pay kiya',
        'Paid by Lane Cart',
      );
  String get weekCollected =>
      _t('हफ़्ते का कलेक्शन', 'Week collected', 'Week collected');
  String get monthCollected =>
      _t('महीने का कलेक्शन', 'Month collected', 'Month collected');
  String get noTxnRecords => _t(
        'अभी कोई लेन-देन रिकॉर्ड नहीं',
        'Abhi koi transaction record nahi',
        'No transaction records yet',
      );
  String get cashCollectionsLedger => _t(
        'कैश कलेक्शन (ऑर्डर)',
        'Cash collection (orders)',
        'Cash collections (orders)',
      );
  String get orderTxnLedger => _t(
        'ऑर्डर ट्रांज़ैक्शन',
        'Order transactions',
        'Order transactions',
      );
  String get settlementTxnLedger => _t(
        'सेटलमेंट रिकॉर्ड',
        'Settlement records',
        'Settlement records',
      );
  String get payoutTxnLedger => _t(
        'पेआउट रिकॉर्ड',
        'Payout records',
        'Payout records',
      );
  String get remittedToLaneCart => _t(
        'Lane Cart को भेजी राशि',
        'Lane Cart ko bheji rashi',
        'Remitted to Lane Cart',
      );
  String get paidToLaneCart => _t(
        'Lane Cart को भुगतान',
        'Lane Cart ko payment',
        'Paid to Lane Cart',
      );
  String get receivedFromLaneCart => _t(
        'Lane Cart से मिला',
        'Lane Cart se mila',
        'Received from Lane Cart',
      );
  String get tapForRecords => _t(
        'रिकॉर्ड देखने के लिए टैप करें',
        'Record dekhne ke liye tap karo',
        'Tap to view records',
      );
  String get collectedOrders =>
      _t('एकत्रित ऑर्डर', 'Collected orders', 'Collected orders');
  String get collectedOrdersSub => _t(
        'दरवाज़े पर लिया कैश / UPI',
        'Door pe liya cash / UPI',
        'Cash / UPI you collected at the door',
      );
  String get yesterday => _t('कल', 'Kal', 'Yesterday');
  String get settlements =>
      _t('सेटलमेंट', 'Settlements', 'Settlements');
  String get settlementsSub => _t(
        'एडमिन अपडेट करता है — ऐप में अपने आप दिखता है',
        'Admin update karta hai — app mein auto dikhta hai',
        'Updated by Lane Cart admin — syncs here automatically',
      );
  String get todaysCollections => _t(
        'आज का कलेक्शन',
        "Aaj ka collection",
        "Today's collections",
      );
  String get basicInfo =>
      _t('बुनियादी जानकारी', 'Basic info', 'Basic info');
  String get idDocuments =>
      _t('ID दस्तावेज़', 'ID documents', 'ID documents');
  String get fullNameLabel =>
      _t('पूरा नाम', 'Full name', 'Full name');
  String get phoneLabel => _t('फ़ोन', 'Phone', 'Phone');
  String get emailLabel => _t('ईमेल', 'Email', 'Email');
  String get cityLabel => _t('शहर', 'City', 'City');
  String get aadhaarLabel => _t('आधार', 'Aadhaar', 'Aadhaar');
  String get panLabel => _t('PAN', 'PAN', 'PAN');
  String get personalSaved => _t(
        'व्यक्तिगत विवरण सेव हो गए',
        'Personal details save ho gaye',
        'Personal details saved',
      );
  String get fillPersonalRequired => _t(
        'कृपया नाम, 10 अंकों का फ़ोन, ईमेल और शहर भरें',
        'Please name, 10-digit phone, email aur city bharein',
        'Please fill name, 10-digit phone, email & city',
      );
  String get vehicleSaved => _t(
        'वाहन विवरण सेव हो गए',
        'Vehicle details save ho gaye',
        'Vehicle details saved',
      );
  String get fillVehicleRequired => _t(
        'कृपया वाहन प्रकार, नंबर और मॉडल भरें',
        'Please vehicle type, number aur model bharein',
        'Please fill vehicle type, number and model',
      );
  String get vehicleSection => _t('वाहन', 'Vehicle', 'Vehicle');
  String get documentsSection =>
      _t('दस्तावेज़', 'Documents', 'Documents');
  String get typeLabel => _t('प्रकार', 'Type', 'Type');
  String get numberLabel => _t('नंबर', 'Number', 'Number');
  String get modelLabel => _t('मॉडल', 'Model', 'Model');
  String get colorLabel => _t('रंग', 'Color', 'Color');
  String get licenceLabel =>
      _t('ड्राइविंग लाइसेंस', 'Driving licence', 'Driving licence');
  String get bankAccount =>
      _t('बैंक खाता', 'Bank account', 'Bank account');
  String get payoutSettings =>
      _t('पेआउट सेटिंग्स', 'Payout settings', 'Payout settings');
  String get accountHolderLabel =>
      _t('खाताधारक', 'Account holder', 'Account holder');
  String get bankLabel => _t('बैंक', 'Bank', 'Bank');
  String get accountNoLabel =>
      _t('खाता संख्या', 'Account no.', 'Account no.');
  String get ifscLabel => _t('IFSC', 'IFSC', 'IFSC');
  String get upiIdLabel => _t('UPI ID', 'UPI ID', 'UPI ID');
  String get bankSaved => _t(
        'बैंक और पेआउट विवरण सेव हो गए',
        'Bank & payout details save ho gaye',
        'Bank & payout details saved',
      );
  String get fillBankRequired => _t(
        'कृपया खाताधारक, बैंक, खाता संख्या और IFSC भरें',
        'Please account holder, bank, account no. & IFSC bharein',
        'Please fill account holder, bank, account no. & IFSC',
      );
  String get appSection => _t('ऐप', 'App', 'App');
  String get companySection =>
      _t('कंपनी', 'Company', 'Company');
  String aboutBody(String brand) => _t(
        '$brand लखनऊ में स्थानीय बाज़ारों को ग्राहकों से जोड़ता है।',
        '$brand Lucknow mein local markets ko customers se jodta hai.',
        '$brand connects local markets with customers for next-day delivery across Lucknow.',
      );
  String get nameLabel => _t('नाम', 'Name', 'Name');
  String get taglineLabel =>
      _t('टैगलाइन', 'Tagline', 'Tagline');
  String get versionLabel =>
      _t('वर्शन', 'Version', 'Version');
  String get marketLabel =>
      _t('मार्केट', 'Market', 'Market');
  String get websiteLabel =>
      _t('वेबसाइट', 'Website', 'Website');
  String get deliveryGuidelines => _t(
        'डिलीवरी गाइडलाइन',
        'Delivery guidelines',
        'Delivery guidelines',
      );
  String get partnerConduct =>
      _t('पार्टनर आचरण', 'Partner conduct', 'Partner conduct');
  String get safetyRules =>
      _t('सुरक्षा नियम', 'Safety rules', 'Safety rules');
  String get payoutsAccount => _t(
        'पेआउट और खाता',
        'Payouts & account',
        'Payouts & account',
      );
  String get tapToCall =>
      _t('कॉल करने के लिए टैप करें', 'Call ke liye tap karo', 'Tap to call');
  String get tapToChat =>
      _t('चैट के लिए टैप करें', 'Chat ke liye tap karo', 'Tap to chat');
  String get tapToEmail => _t(
        'ईमेल के लिए टैप करें',
        'Email ke liye tap karo',
        'Tap to email',
      );
  String get couldNotOpenDialer => _t(
        'फ़ोन डायलर नहीं खुल सका',
        'Phone dialer nahi khul paya',
        'Could not open phone dialer',
      );
  String get couldNotOpenWhatsApp => _t(
        'WhatsApp नहीं खुल सका',
        'WhatsApp nahi khul paya',
        'Could not open WhatsApp',
      );
  String get couldNotOpenEmail => _t(
        'ईमेल ऐप नहीं खुल सका',
        'Email app nahi khul paya',
        'Could not open email app',
      );
  String get howDeliveriesNote => _t(
        'हर Lane Cart डिलीवरी के लिए यह फ़्लो अपनाएँ — ONLINE से लेकर पेआउट तक।',
        'Har Lane Cart delivery ke liye ye flow follow karo — ONLINE se lekar payout tak.',
        'Follow this flow for every Lane Cart delivery — from ONLINE to completed payout.',
      );
  String get stepGoOnline =>
      _t('ONLINE जाएँ', 'ONLINE jao', 'Go ONLINE');
  String get stepGoOnlineBody => _t(
        'होम पर तभी ONLINE करें जब आप डिलीवरी स्वीकार करने के लिए तैयार हों।',
        'Home pe tabhi ONLINE karo jab aap delivery accept karne ke liye ready ho.',
        'On Home, switch to ONLINE only when you are ready to accept deliveries.',
      );
  String get stepGetRequest =>
      _t('अनुरोध पाएँ', 'Request pao', 'Get a request');
  String get stepGetRequestBody => _t(
        'वेंडर जब ऑर्डर Preparing करे, आपको नया डिलीवरी पॉपअप और कार्ड मिलता है।',
        'Vendor jab order Preparing kare, aapko naya delivery popup aur card milta hai.',
        'When a vendor marks an order as Preparing, you get a new delivery popup and card.',
      );
  String get stepAccept =>
      _t('ऑर्डर स्वीकार करें', 'Order accept karo', 'Accept the order');
  String get stepAcceptBody => _t(
        'Accept दबाएँ। पहले स्वीकार करने वाले राइडर को ऑर्डर मिलता है।',
        'Accept dabao. Pehle accept karne wale rider ko order milta hai.',
        'Tap Accept. First rider to accept gets the order. Multiple active orders are allowed.',
      );
  String get stepPickup =>
      _t('दुकान से पिकअप', 'Shop se pickup', 'Pickup from shop');
  String get stepPickupBody => _t(
        'ऑर्डर डिटेल खोलें, Maps से वेंडर जाएँ, आइटम चेक करें, फिर पिकअप मार्क करें।',
        'Order details kholo, Maps se vendor jao, items check karo, phir pickup mark karo.',
        'Open order details, navigate to the vendor with Google Maps, verify items, then mark Order picked.',
      );
  String get stepDeliver =>
      _t('ग्राहक तक डिलीवर', 'Customer tak deliver', 'Deliver to customer');
  String get stepDeliverBody => _t(
        'ग्राहक पते पर जाएँ। ड्रॉप पर GPS के साथ डिलीवरी फ़ोटो लें।',
        'Customer address pe jao. Drop pe GPS ke saath delivery photo lo.',
        'Go to the customer address. At drop, take a delivery photo with GPS, then continue.',
      );
  String get stepCollect => _t(
        'पेमेंट लें और पूरा करें',
        'Payment lo aur complete karo',
        'Collect payment & complete',
      );
  String get stepCollectBody => _t(
        'कैश लें या ऑनलाइन UPI कन्फ़र्म करें, फिर ऑर्डर पूरा करें।',
        'Cash lo ya online UPI confirm karo, phir order complete karo.',
        'Collect cash or confirm online UPI payment, then finish the order. Earnings settle as per your payout mode.',
      );
  String get retryConnection => _t(
        'कनेक्शन फिर आज़माएँ',
        'Connection phir try karo',
        'Retry connection',
      );
  String get phoneStar => _t('फ़ोन *', 'Phone *', 'Phone *');
  String get typeField => _t('प्रकार', 'Type', 'Type');
  String get numberStar => _t('नंबर *', 'Number *', 'Number *');
  String get noActiveOrders => _t(
        'अभी कोई सक्रिय ऑर्डर नहीं',
        'Abhi koi active order nahi',
        'No active orders right now',
      );
  String get noCompletedOrders => _t(
        'अभी कोई पूर्ण ऑर्डर नहीं',
        'Abhi koi completed order nahi',
        'No completed orders yet',
      );
  String get orderDetails =>
      _t('ऑर्डर विवरण', 'Order details', 'Order details');
  String get vendorAddressTitle =>
      _t('वेंडर का पता', "Vendor ka address", "Vendor's address");
  String get customerAddressTitle =>
      _t('ग्राहक का पता', "Customer ka address", "Customer's address");
  String get productDetails =>
      _t('प्रोडक्ट विवरण', 'Product details', 'Product details');
  String get deliveryNote =>
      _t('डिलीवरी नोट', 'Delivery note', 'Delivery note');
  String get pickupShort => _t('पिकअप', 'Pickup', 'Pickup');
  String get dropShort => _t('ड्रॉप', 'Drop', 'Drop');
  String get totalToCollect =>
      _t('कुल वसूली', 'Total to collect', 'Total to collect');
  String get howCustomerPaying => _t(
        'ग्राहक कैसे भुगतान कर रहा है?',
        'Customer kaise pay kar raha hai?',
        'How is the customer paying?',
      );
  String get collectCash =>
      _t('कैश लें', 'Cash collect karo', 'Collect cash');
  String get cashCollected =>
      _t('कैश मिल गया', 'Cash collected', 'Cash collected');
  String get customerPaid =>
      _t('ग्राहक ने भुगतान किया', 'Customer paid', 'Customer paid');
  String get paymentProofTitle => _t(
        'पेमेंट प्रूफ़',
        'Payment proof',
        'Payment proof',
      );
  String get paymentProofHint => _t(
        'UPI / बैंक स्क्रीनशॉट फ़ोटो अपलोड करें — बिना प्रूफ़ Online confirm नहीं होगा।',
        'UPI / bank screenshot photo upload karo — bina proof Online confirm nahi hoga.',
        'Upload a UPI / bank screenshot. Online confirm needs this proof.',
      );
  String get paymentProofRequired => _t(
        'पहले पेमेंट प्रूफ़ फ़ोटो लें या गैलरी से चुनें',
        'Pehle payment proof photo lo ya gallery se choose karo',
        'Take or pick a payment proof photo first',
      );
  String get takeProofPhoto =>
      _t('फ़ोटो लें', 'Photo lo', 'Take photo');
  String get pickFromGallery =>
      _t('गैलरी', 'Gallery', 'Gallery');
  String get removePhoto =>
      _t('फ़ोटो हटाएँ', 'Photo hatao', 'Remove photo');
  String customerMustPayCash(String amount) => _t(
        'ग्राहक को $amount कैश में भुगतान करना होगा।',
        'Customer ko $amount cash mein pay karna hoga.',
        'Customer must pay $amount in cash.',
      );
  String payToName(String name) =>
      _t('$name को भुगतान', 'Pay to $name', 'Pay to $name');
  String amountWithValue(String amount) =>
      _t('राशि $amount', 'Amount $amount', 'Amount $amount');
  String get photoLocationRequired => _t(
        'डिलीवर करने से पहले फ़ोटो और लाइव लोकेशन ज़रूरी है।',
        'Deliver karne se pehle photo aur live location zaroori hai.',
        'Photo + live location required before delivered.',
      );

  // —— Footer / help ——
  String get whyLaneCart =>
      _t('लेन कार्ट क्यों?', 'Why Lane Cart?', 'Why Lane Cart?');
  String get howDeliveriesWork => _t(
        'डिलीवरी कैसे काम करती है',
        'Deliveries kaise kaam karti hain',
        'How deliveries work',
      );
  String get contactSupport =>
      _t('सपोर्ट से संपर्क', 'Contact support', 'Contact support');
  String get help => _t('मदद', 'Help', 'Help');
  String get support => _t('सपोर्ट', 'Support', 'Support');
  String get delivered => _t('डिलीवर हो गया', 'Delivered', 'Delivered');
  String get cancelled => _t('रद्द', 'Cancelled', 'Cancelled');
  String get pickedStatus => _t('पिकअप हो गया', 'Picked', 'Picked');
  String get acceptedStatus =>
      _t('स्वीकार', 'Accepted', 'Accepted');
  String get newRequestStatus =>
      _t('नया अनुरोध', 'New request', 'New request');
  String get statusNew => _t('नया', 'New', 'New');
  String get goToPickup =>
      _t('पिकअप पर जाएँ', 'Pickup pe jao', 'Go to pickup');
  String get outForDelivery =>
      _t('डिलीवरी के लिए निकले', 'Out for delivery', 'Out for delivery');
  String get orderCancelled =>
      _t('ऑर्डर रद्द', 'Order cancelled', 'Order cancelled');
  String get orderTotal =>
      _t('ऑर्डर कुल', 'Order total', 'Order total');
  String get noDeliveriesYet => _t(
        'अभी कोई डिलीवरी नहीं',
        'Abhi koi delivery nahi',
        'No deliveries yet',
      );
  String get noCollectedOrders => _t(
        'कोई एकत्रित ऑर्डर नहीं',
        'Koi collected order nahi',
        'No collected orders',
      );
  String get noSettlementsYet => _t(
        'अभी कोई सेटलमेंट नहीं',
        'Abhi koi settlement nahi',
        'No settlements yet',
      );
  String get noHistoryRides => _t(
        'पिछले 3 महीनों में कोई पूर्ण राइड नहीं',
        'Last 3 months mein koi completed ride nahi',
        'No completed rides in the last 3 months',
      );
  String get noReturnJobs => _t(
        'कोई खुला रिटर्न या एक्सचेंज नहीं',
        'Koi open return ya exchange nahi',
        'No open return or exchange jobs',
      );
  String get markedPicked => _t(
        'ऑर्डर पिकअप मार्क हो गया',
        'Order pickup mark ho gaya',
        'Order marked as picked — admin panel updated',
      );
  String get takePhotoFirst => _t(
        'पहले डिलीवरी फ़ोटो लें — फिर डिलीवर मार्क करें',
        'Pehle delivery photo lo — phir deliver mark karo',
        'Take a delivery photo first — then Mark delivered',
      );
  String get couldNotOpenMaps => _t(
        'Google Maps नहीं खुल सका',
        'Google Maps nahi khul paya',
        'Could not open Google Maps',
      );
  String get addressNotAvailable => _t(
        'पता उपलब्ध नहीं है',
        'Address available nahi hai',
        'Address not available',
      );
  String get couldNotOpenCamera => _t(
        'कैमरा नहीं खुल सका। अनुमति दें और फिर कोशिश करें।',
        'Camera nahi khul paya. Permission do aur phir try karo.',
        'Could not open camera. Allow camera permission and try again.',
      );
  String get cameraPermissionError => _t(
        'कैमरा/गैलरी नहीं खुल सकी। ऐप अनुमति जाँचें।',
        'Camera/gallery nahi khul payi. App permissions check karo.',
        'Could not open camera/gallery. Check app permissions.',
      );
  String get unableToDeliver => _t(
        'डिलीवर नहीं कर पाए',
        'Deliver nahi kar paye',
        'Unable to deliver',
      );
  String get unableToDeliverHint => _t(
        'कारण चुनें — ऑर्डर दूसरे राइडर्स के लिए फिर खुल जाएगा।',
        'Reason choose karo — order doosre riders ke liye phir open ho jayega.',
        'Pick a reason — the order will reopen for other riders.',
      );
  String get reasonCustomerUnavailable => _t(
        'ग्राहक उपलब्ध नहीं',
        'Customer available nahi',
        'Customer not available',
      );
  String get reasonWrongAddress => _t(
        'गलत पता',
        'Galat address',
        'Wrong address',
      );
  String get reasonCustomerRefused => _t(
        'ग्राहक ने मना किया',
        'Customer ne mana kiya',
        'Customer refused',
      );
  String get reasonUnreachable => _t(
        'कॉल / संपर्क नहीं हो पाया',
        'Call / contact nahi ho paya',
        'Could not reach customer',
      );
  String get reasonOther => _t('अन्य', 'Other', 'Other');
  String get addShortNote => _t(
        'संक्षिप्त नोट लिखें',
        'Short note likho',
        'Add a short note',
      );
  String get submitUnableToDeliver => _t(
        'रिलीज़ करें',
        'Release karo',
        'Release order',
      );
  String get unableToDeliverDone => _t(
        'ऑर्डर रिलीज़ हो गया — अन्य राइडर्स को दिखेगा',
        'Order release ho gaya — other riders ko dikhega',
        'Order released — other riders can take it',
      );
  String get cancelAction => _t('रद्द', 'Cancel', 'Cancel');
}
