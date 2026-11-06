import 'app_language.dart';

/// Central UI copy: Hindi, Hinglish, English.
class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  String _t(String hi, String hinglish, String en) => switch (language) {
        AppLanguage.hindi => hi,
        AppLanguage.hinglish => hinglish,
        AppLanguage.english => en,
      };

  // —— Language picker ——
  String get chooseLanguage =>
      _t('अपनी भाषा चुनें', 'Apni language choose karo', 'Choose your language');
  String get chooseLanguageSubtitle => _t(
        'आप इसे कभी भी प्रोफ़ाइल से बदल सकते हैं',
        'Ye baad mein Profile se change kar sakte ho',
        'You can change this anytime from Profile',
      );
  String get continueLabel => _t('जारी रखें', 'Continue', 'Continue');
  String get languageMenu => _t('भाषा', 'Language', 'Language');
  String get appLanguage =>
      _t('ऐप की भाषा', 'App language', 'App language');
  String get changeLanguage =>
      _t('भाषा बदलें', 'Language badlo', 'Change language');

  // —— Common ——
  String get cancel => _t('रद्द करें', 'Cancel', 'Cancel');
  String get save => _t('सेव करें', 'Save', 'Save');
  String get retry => _t('फिर कोशिश करें', 'Retry', 'Retry');
  String get ok => _t('ठीक है', 'OK', 'OK');
  String get loading => _t('लोड हो रहा है…', 'Loading…', 'Loading…');
  String get back => _t('वापस', 'Back', 'Back');
  String get delete => _t('हटाएँ', 'Delete', 'Delete');
  String get confirm => _t('पुष्टि करें', 'Confirm', 'Confirm');
  String get yes => _t('हाँ', 'Yes', 'Yes');
  String get clear => _t('साफ़ करें', 'Clear', 'Clear');
  String get copy => _t('कॉपी', 'Copy', 'Copy');
  String get somethingWrong => _t(
        'कुछ गलत हो गया। कृपया फिर कोशिश करें।',
        'Kuch galat ho gaya. Phir try karo.',
        'Something went wrong. Please try again.',
      );

  // —— Nav ——
  String get navHome => _t('होम', 'Home', 'Home');
  String get navExplore => _t('एक्सप्लोर', 'Explore', 'Explore');
  String get navCart => _t('कार्ट', 'Cart', 'Cart');
  String get navEnquiry => _t('एन्क्वायरी', 'Enquiry', 'Enquiry');
  String get navProfile => _t('प्रोफ़ाइल', 'Profile', 'Profile');

  // —— Auth ——
  String get signIn => _t('साइन इन', 'Sign in', 'Sign in');
  String get signInToContinue =>
      _t('जारी रखने के लिए साइन इन करें', 'Continue ke liye sign in karo', 'Sign in to continue');
  String get welcomeBack =>
      _t('वापसी पर स्वागत है', 'Welcome back', 'Welcome back');
  String get enterMobilePassword => _t(
        'जारी रखने के लिए मोबाइल और पासवर्ड दर्ज करें।',
        'Continue ke liye mobile aur password daalo.',
        'Enter your mobile and password to continue.',
      );
  String get mobileNumber =>
      _t('मोबाइल नंबर', 'Mobile number', 'Mobile number');
  String get password => _t('पासवर्ड', 'Password', 'Password');
  String get yourPassword =>
      _t('आपका पासवर्ड', 'Your password', 'Your password');
  String get forgotPassword =>
      _t('पासवर्ड भूल गए?', 'Password bhool gaye?', 'Forgot password?');
  String get createAnAccount =>
      _t('खाता बनाएँ', 'Account banao', 'Create an account');
  String get continueAsGuest =>
      _t('गेस्ट के रूप में जारी रखें', 'Guest ki tarah continue karo', 'Continue as guest');
  String get createAccount =>
      _t('खाता बनाएँ', 'Create account', 'Create account');
  String get yourDetails =>
      _t('आपकी जानकारी', 'Your details', 'Your details');
  String get fullName => _t('पूरा नाम', 'Full name', 'Full name');
  String get emailOptional =>
      _t('ईमेल (वैकल्पिक)', 'Email (optional)', 'Email (optional)');
  String get setPassword =>
      _t('पासवर्ड सेट करें', 'Password set karo', 'Set password');
  String get createYourPassword =>
      _t('अपना पासवर्ड बनाएँ', 'Apna password banao', 'Create your password');
  String get createPassword =>
      _t('पासवर्ड बनाएँ', 'Create password', 'Create password');
  String get atLeast6Chars => _t(
        'कम से कम 6 अक्षर',
        'Kam se kam 6 characters',
        'At least 6 characters',
      );
  String get confirmPassword =>
      _t('पासवर्ड पुष्टि करें', 'Password confirm karo', 'Confirm password');
  String get reenterPassword => _t(
        'पासवर्ड फिर से दर्ज करें',
        'Password dobara daalo',
        'Re-enter password exactly',
      );
  String get accountFound =>
      _t('खाता मिला', 'Account mil gaya', 'Account found');
  String get mobileRegistered => _t(
        'यह मोबाइल पहले से रजिस्टर्ड है',
        'Ye mobile pehle se registered hai',
        'This mobile is registered',
      );
  String get deliveryAddress =>
      _t('डिलीवरी पता', 'Delivery address', 'Delivery address');
  String get addDeliveryAddress =>
      _t('डिलीवरी पता जोड़ें', 'Delivery address add karo', 'Add delivery address');
  String get remindMeLater =>
      _t('बाद में याद दिलाएँ', 'Baad mein yaad dilao', 'Remind me later');
  String get saveAddressContinue => _t(
        'पता सेव करें और जारी रखें',
        'Address save karke continue karo',
        'Save address & continue',
      );
  String get resetPasswordQ =>
      _t('पासवर्ड रीसेट करें?', 'Password reset karein?', 'Reset password?');
  String get enterYourPassword =>
      _t('अपना पासवर्ड दर्ज करें', 'Apna password daalo', 'Enter your password');
  String get couldNotSignIn => _t(
        'साइन इन नहीं हो सका। मोबाइल और पासवर्ड जाँचें।',
        'Sign in nahi ho paya. Mobile aur password check karo.',
        'Could not sign in. Check mobile and password.',
      );
  String get accountCreatedSignIn => _t(
        'खाता बन गया। अपने पासवर्ड से साइन इन करें।',
        'Account ban gaya. Apne password se sign in karo.',
        'Account created. Sign in with your password.',
      );

  // —— Profile ——
  String get profile => _t('प्रोफ़ाइल', 'Profile', 'Profile');
  String get guest => _t('गेस्ट', 'Guest', 'Guest');
  String welcomeName(String name) => _t(
        'नमस्ते, $name',
        'Welcome, $name',
        'Welcome, $name',
      );
  String get signInToSeeDetails => _t(
        'अपनी जानकारी देखने के लिए साइन इन करें',
        'Details dekhne ke liye sign in karo',
        'Sign in to see your details',
      );
  String get account => _t('खाता', 'Account', 'Account');
  String get orders => _t('ऑर्डर', 'Orders', 'Orders');
  String get ordersSubtitle => _t(
        'डिलीवरी और पिछले ऑर्डर देखें',
        'Delivery aur past orders dekho',
        'Track deliveries and past orders',
      );
  String get wishlist => _t('विशलिस्ट', 'Wishlist', 'Wishlist');
  String get wishlistSubtitle => _t(
        'बाद के लिए सेव किए प्रोडक्ट',
        'Baad ke liye saved products',
        'Saved products for later',
      );
  String get myAccount => _t('मेरा खाता', 'My account', 'My account');
  String get signInMobilePassword => _t(
        'मोबाइल और पासवर्ड से साइन इन करें',
        'Mobile aur password se sign in karo',
        'Sign in with mobile and password',
      );
  String get myAddresses =>
      _t('मेरे पते', 'My addresses', 'My addresses');
  String get addADeliveryAddress => _t(
        'डिलीवरी पता जोड़ें',
        'Delivery address add karo',
        'Add a delivery address',
      );
  String get totalOrders =>
      _t('कुल ऑर्डर', 'Total orders', 'Total orders');
  String get helpSupport =>
      _t('मदद और सपोर्ट', 'Help & support', 'Help & support');
  String get callOrWhatsAppEither => _t(
        'कॉल या WhatsApp — कोई भी नंबर',
        'Call ya WhatsApp — koi bhi number',
        'Call or WhatsApp — either number works',
      );
  String get faqsAndMessage =>
      _t('FAQ और संदेश', 'FAQs & message', 'FAQs & message');
  String get policiesAndGuidelines => _t(
        'नीतियाँ और दिशानिर्देश',
        'Policies & guidelines',
        'Policies & guidelines',
      );
  String get termsOfService =>
      _t('सेवा की शर्तें', 'Terms of Service', 'Terms of Service');
  String get privacyPolicy =>
      _t('गोपनीयता नीति', 'Privacy Policy', 'Privacy Policy');
  String get openInBrowser =>
      _t('ब्राउज़र में खोलें', 'Browser mein kholo', 'Open in browser');
  String get byContinuingYouAgree => _t(
        'आगे बढ़कर आप सहमत हैं: ',
        'Aage badhkar aap sahmat hain: ',
        'By continuing, you agree to our ',
      );
  String get call => _t('कॉल', 'Call', 'Call');
  String get whatsappShort => _t('WA', 'WA', 'WA');
  String get signOut => _t('साइन आउट', 'Sign out', 'Sign out');
  String get signOutQ => _t('साइन आउट करें?', 'Sign out?', 'Sign out?');
  String get signOutBody => _t(
        'विशलिस्ट और कार्ट इस डिवाइस पर रहेंगे। खाते का नाम और मोबाइल साफ़ हो जाएगा।',
        'Wishlist aur cart is device pe rahenge. Account name aur mobile clear ho jayega.',
        'Your saved wishlist and cart stay on this device. Account name and mobile will be cleared.',
      );
  String get myOrders => _t('मेरे ऑर्डर', 'My orders', 'My orders');
  String get enquiryOrders =>
      _t('एन्क्वायरी ऑर्डर', 'Enquiry orders', 'Enquiry orders');
  String get noOrdersYet =>
      _t('अभी कोई ऑर्डर नहीं', 'Abhi koi order nahi', 'No orders yet');
  String get noOrdersHint => _t(
        'कार्ट से ऑर्डर करें, या मैच हुई एन्क्वायरी से Request to order करें।',
        'Cart se order karo, ya matched enquiry se Request to order karo.',
        'Place an order from Cart, or request to order from a matched enquiry.',
      );
  String get wishlistEmpty =>
      _t('विशलिस्ट खाली है', 'Wishlist khali hai', 'Your wishlist is empty');
  String get wishlistEmptyHint => _t(
        'किसी भी प्रोडक्ट पर दिल टैप करके यहाँ सेव करें।',
        'Kisi bhi product pe heart tap karke yahan save karo.',
        'Tap the heart on any product to save it here.',
      );
  String get noSavedAddresses =>
      _t('कोई सेव पता नहीं', 'Koi saved address nahi', 'No saved addresses');
  String get addAddress => _t('पता जोड़ें', 'Address add karo', 'Add address');
  String get editAddress =>
      _t('पता संपादित करें', 'Address edit karo', 'Edit address');
  String get saveAddress =>
      _t('पता सेव करें', 'Address save karo', 'Save address');
  String get changePassword =>
      _t('पासवर्ड बदलें', 'Password badlo', 'Change password');
  String get saveChanges =>
      _t('बदलाव सेव करें', 'Changes save karo', 'Save changes');
  String get updateDetailsHint => _t(
        'ऑर्डर और डिलीवरी के लिए अपनी जानकारी अपडेट करें।',
        'Order aur delivery ke liye apni details update karo.',
        'Update your details for orders and delivery.',
      );

  // —— Cart ——
  String get empty => _t('खाली', 'Empty', 'Empty');
  String get syncing => _t('सिंक हो रहा है…', 'Syncing…', 'Syncing…');
  String itemsCount(int n) => n == 1
      ? _t('1 आइटम', '1 item', '1 item')
      : _t('$n आइटम', '$n items', '$n items');
  String get addMore => _t('और जोड़ें', 'Add more', 'Add more');
  String get addMoreProducts =>
      _t('और प्रोडक्ट जोड़ें', 'Aur products add karo', 'Add more products');
  String get cartEmpty =>
      _t('आपकी कार्ट खाली है', 'Cart khali hai', 'Your cart is empty');
  String get cartEmptyHint => _t(
        'होम या एक्सप्लोर से प्रोडक्ट जोड़ें — उसी दिन डिलीवरी।',
        'Home ya Explore se products add karo — same-day delivery.',
        'Add products from Home or Explore to order same-day delivery.',
      );
  String get priceDetails =>
      _t('कीमत विवरण', 'Price details', 'Price details');
  String get productTotal =>
      _t('प्रोडक्ट कुल', 'Product total', 'Product total');
  String get extraCharges =>
      _t('अतिरिक्त शुल्क', 'Extra charges', 'Extra charges');
  String get deliveryCharge =>
      _t('डिलीवरी शुल्क', 'Delivery charge', 'Delivery charge');
  String get freeDelivery =>
      _t('मुफ़्त डिलीवरी', 'Free delivery', 'Free delivery');
  String get freeDeliveryAbove1499 => _t(
        '₹1499+ ऑर्डर पर मुफ़्त डिलीवरी',
        '₹1499+ order pe free delivery',
        'Free delivery on orders ₹1499+',
      );
  String get freeDeliveryThreeProductsApplied => _t(
        '3+ प्रोडक्ट पर मुफ़्त डिलीवरी लागू',
        '3+ products par free delivery laagu',
        'Free delivery applied on 3+ products',
      );
  String freeDeliveryProductsRemainingHint(int remaining) => _t(
        'मुफ़्त डिलीवरी के लिए $remaining और प्रोडक्ट जोड़ें',
        'Free delivery ke liye $remaining aur product jodein',
        'Add $remaining more product${remaining == 1 ? '' : 's'} for free delivery',
      );
  String get freeDeliveryAbove1499OrThreeProducts => _t(
        '3 प्रोडक्ट या ₹1499+ ऑर्डर पर मुफ़्त डिलीवरी',
        '3 products ya ₹1499+ order pe free delivery',
        'Free delivery on 3+ products or orders ₹1499+',
      );
  String firstOrdersFreeDeliveryHint(int remaining) => _t(
        'Pehle 3 orders par free delivery · $remaining baaki',
        'Pehle 3 orders par free delivery · $remaining baaki',
        'Free delivery on your first 3 orders · $remaining left',
      );
  String get calculating =>
      _t('गणना…', 'Calculating…', 'Calculating…');
  String get orderTotal =>
      _t('ऑर्डर कुल', 'Order total', 'Order total');
  String get couponCode =>
      _t('कूपन कोड', 'Coupon code', 'Coupon code');
  String get applyCoupon =>
      _t('लगादो', 'Apply', 'Apply');
  String get removeCoupon =>
      _t('हटाएँ', 'Remove', 'Remove');
  String get couponApplied =>
      _t('कूपन लागू', 'Coupon applied', 'Coupon applied');
  String get enterCouponCode => _t(
        'कूपन कोड दर्ज करें',
        'Coupon code daalo',
        'Enter coupon code',
      );
  String get discount => _t('छूट', 'Discount', 'Discount');
  String get sameDay => _t('उसी दिन', 'Same day', 'Same day');
  String get nextDay => sameDay;
  String get placeOrder =>
      _t('ऑर्डर करें', 'Place order', 'Place order');
  String get waitingApproval =>
      _t('अप्रूवल का इंतज़ार', 'Waiting approval', 'Waiting approval');
  String get placingOrder =>
      _t('ऑर्डर लग रहा है…', 'Order place ho raha hai…', 'Placing order…');

  // —— Payment ——
  String get payment => _t('पेमेंट', 'Payment', 'Payment');
  String get choosePaymentMethod => _t(
        'पेमेंट तरीका चुनें',
        'Payment method choose karo',
        'Choose payment method',
      );
  String get paymentMethodHint => _t(
        'कैश ऑन डिलीवरी चुनें, या UPI से भुगतान करें — Lane Cart पेमेंट वेरिफाई करेगा।',
        'Cash on Delivery choose karo, ya UPI se pay karo — Lane Cart payment verify karega.',
        'Pick Cash on Delivery, or pay with UPI — Lane Cart will verify the payment.',
      );
  String get enquiryUpiOnlyHint => _t(
        'एन्क्वायरी प्रोडक्ट सिर्फ UPI से — COD उपलब्ध नहीं। Lane Cart पेमेंट वेरिफाई करेगा।',
        'Enquiry product sirf UPI se — COD available nahi. Lane Cart payment verify karega.',
        'Enquiry products are UPI-only — COD is not available. Lane Cart will verify payment.',
      );
  String get cashOnDelivery =>
      _t('कैश ऑन डिलीवरी', 'Cash on Delivery', 'Cash on Delivery');
  String get orderSummary =>
      _t('ऑर्डर सारांश', 'Order summary', 'Order summary');
  String get items => _t('आइटम', 'Items', 'Items');
  String get name => _t('नाम', 'Name', 'Name');
  String get mobile => _t('मोबाइल', 'Mobile', 'Mobile');
  String get selectPaymentMethod => _t(
        'ऑर्डर करने के लिए पेमेंट तरीका चुनें',
        'Order ke liye payment method choose karo',
        'Select a payment method to place your order',
      );
  String get orderPlacedSuccessfully => _t(
        'ऑर्डर सफलतापूर्वक लग गया',
        'Order successfully place ho gaya',
        'Order placed successfully',
      );
  String get paidViaUpi => _t(
        'पेमेंट वेरिफाई हो गया (UPI)',
        'Payment verify ho gaya (UPI)',
        'Payment verified (UPI)',
      );
  String get retryPlaceOrder => _t(
        'ऑर्डर दोबारा लगाएँ',
        'Order dobara lagao',
        'Retry place order',
      );
  String get upiConfirmedRetryHint => _t(
        'पेमेंट कन्फर्म है। नया UPI मत खोलो — यही ट्रांजैक्शन से ऑर्डर लगाओ।',
        'Payment confirm hai. Naya UPI mat kholo — isi transaction se order lagao.',
        'Payment confirmed. Don’t open a new UPI — place the order with this transaction.',
      );
  String get payOnDelivery =>
      _t('डिलीवरी पर भुगतान', 'Delivery pe pay', 'Pay on delivery');

  // —— Support ——
  String get faqs => _t('अक्सर पूछे गए सवाल', 'FAQs', 'FAQs');
  String get sendAMessage =>
      _t('संदेश भेजें', 'Message bhejo', 'Send a message');
  String get describeIssueHint => _t(
        'अपनी समस्या लिखें (कम से कम 8 अक्षर)…',
        'Apni problem likho (min 8 characters)…',
        'Describe your issue (min 8 characters)…',
      );
  String get sendMessage =>
      _t('संदेश भेजें', 'Send message', 'Send message');
  String get supportIntro => _t(
        'कॉल या WhatsApp — कोई भी नंबर। ऑर्डर, डिलीवरी या एन्क्वायरी में मदद।',
        'Call ya WhatsApp — koi bhi number. Order, delivery ya enquiry mein help.',
        'Call or WhatsApp either number — we’ll help with orders, delivery, and enquiries.',
      );
  String get faqDeliveryQ => _t(
        'उसी दिन डिलीवरी कैसे काम करती है?',
        'Same-day delivery kaise kaam karti hai?',
        'How does same-day delivery work?',
      );
  String get faqDeliveryA => _t(
        'आज ऑर्डर करें, Lane Cart उसी दिन अमीनाबाद / लखनऊ कवरेज में डिलीवर करता है।',
        'Aaj order karo, Lane Cart same day Aminabad / Lucknow coverage mein deliver karta hai.',
        'Place your order today and Lane Cart delivers the same day in Aminabad / Lucknow coverage.',
      );
  String get faqCancelQ =>
      _t('क्या मैं ऑर्डर रद्द कर सकता हूँ?', 'Kya main order cancel kar sakta hoon?', 'Can I cancel an order?');
  String get faqCancelA => _t(
        'ऑर्डर लगने के बाद ऐप से कैंसल नहीं होता। समस्या हो तो सपोर्ट से संपर्क करें।',
        'Order ke baad app se cancel nahi hota. Problem ho to support contact karo.',
        'Customer cancellation is not available once an order is placed. Contact support if something went wrong.',
      );
  String get faqReturnQ => _t(
        'डैमेज प्रोडक्ट पर return / exchange कैसे होगा?',
        'Damage product pe return / exchange kaise hoga?',
        'How do return / exchange work for damaged products?',
      );
  String get faqReturnA => _t(
        'डिलीवरी के 30 मिनट के अंदर, सिर्फ damaged प्रोडक्ट पर। अगर उसी दुकान पर similar product stock में है तो exchange; नहीं तो return + refund। 30 मिनट के बाद return/exchange का विकल्प नहीं रहेगा।',
        'Delivery ke 30 minute ke andar, sirf damaged product pe. Agar usi shop pe similar product stock mein hai toh exchange; nahi toh return + refund. 30 minute ke baad return/exchange option nahi rahega.',
        'Within 30 minutes of delivery, for damaged products only. Exchange if the same shop has a similar in-stock product; otherwise return with refund. After 30 minutes, return/exchange is no longer available.',
      );
  String get faqEnquiryQ =>
      _t('प्रोडक्ट एन्क्वायरी क्या है?', 'Product Enquiry kya hai?', 'What is Product Enquiry?');
  String get faqEnquiryA => _t(
        'जो चाहिए उसकी फोटो अपलोड करें। हम बाज़ार में खोजकर अपडेट देंगे। मिल जाए तो Request to order कर सकते हैं।',
        'Jo chahiye uski photo upload karo. Hum market mein dhundhkar update denge. Mile to Request to order kar sakte ho.',
        'Upload a photo of what you need. We search the market and update you. If found, you can Request to order from that enquiry.',
      );

  // —— Home / product ——
  String get popularPicks =>
      _t('लोकप्रिय चुनें', 'Popular picks', 'Popular picks');
  String get searchResults =>
      _t('खोज परिणाम', 'Search results', 'Search results');
  String get buyNow => _t('अभी खरीदें', 'Buy now', 'Buy now');
  String get addToCart =>
      _t('कार्ट में डालें', 'Cart mein daalo', 'Add to cart');
  String get outOfStock =>
      _t('स्टॉक खत्म', 'Out of stock', 'Out of stock');
  String get inStock => _t('स्टॉक में', 'In stock', 'In stock');
  String get aboutThisProduct =>
      _t('इस प्रोडक्ट के बारे में', 'Is product ke baare mein', 'About this product');
  String get productDetails =>
      _t('प्रोडक्ट विवरण', 'Product details', 'Product details');
  String get couldNotLoadProducts => _t(
        'प्रोडक्ट लोड नहीं हो सके',
        'Products load nahi ho paye',
        'Couldn’t load products',
      );

  // —— Common (extras) ——
  String get viewCart => _t('कार्ट देखें', 'Cart dekho', 'View cart');
  String addedToCartSnack(String name) => _t(
        '$name कार्ट में जोड़ा गया',
        '$name cart mein add ho gaya',
        'Added $name to cart',
      );
  String get addedToWishlist =>
      _t('विशलिस्ट में जोड़ा गया', 'Wishlist mein add ho gaya', 'Added to wishlist');
  String get removedFromWishlist =>
      _t('विशलिस्ट से हटाया गया', 'Wishlist se hata diya', 'Removed from wishlist');
  String get filters => _t('फ़िल्टर', 'Filters', 'Filters');
  String get reset => _t('रीसेट', 'Reset', 'Reset');
  String get category => _t('श्रेणी', 'Category', 'Category');
  String get priceRange => _t('कीमत सीमा', 'Price range', 'Price range');
  String get sortBy => _t('क्रमबद्ध करें', 'Sort by', 'Sort by');
  String get sortPopular => _t('लोकप्रिय', 'Popular', 'Popular');
  String get sortPriceLowHigh =>
      _t('कीमत: कम से ज़्यादा', 'Price: low to high', 'Price: low to high');
  String get sortPriceHighLow =>
      _t('कीमत: ज़्यादा से कम', 'Price: high to low', 'Price: high to low');
  String get inStockOnly => _t('केवल स्टॉक में', 'Sirf in stock', 'In stock only');
  String get showResults => _t('परिणाम दिखाएँ', 'Results dikhao', 'Show results');
  String get appTagline => _t(
        'गली-गली का बाज़ार, आपके दरवाज़े तक',
        'Gali-gali ka bazaar, aapke ghar tak',
        'The lanes, delivered to your door',
      );
  String get updating => _t('अपडेट हो रहा है…', 'Update ho raha hai…', 'Updating…');
  String get saving => _t('सेव हो रहा है…', 'Save ho raha hai…', 'Saving…');
  String get placing => _t('लग रहा है…', 'Place ho raha hai…', 'Placing…');
  String get checking => _t('जाँच हो रही है…', 'Check ho raha hai…', 'Checking…');
  String get done => _t('हो गया', 'Done', 'Done');
  String get goBack => _t('वापस जाएँ', 'Wapas jao', 'Go back');
  String get live => _t('लाइव', 'Live', 'Live');
  String get quantity => _t('मात्रा', 'Quantity', 'Quantity');
  String get subtotal => _t('उप-कुल', 'Subtotal', 'Subtotal');
  String get delivery => _t('डिलीवरी', 'Delivery', 'Delivery');
  String get market => _t('बाज़ार', 'Market', 'Market');
  String get defaultLabel => _t('डिफ़ॉल्ट', 'Default', 'Default');
  String get no => _t('नहीं', 'No', 'No');
  String get gallery => _t('गैलरी', 'Gallery', 'Gallery');
  String get camera => _t('कैमरा', 'Camera', 'Camera');
  String get reviews => _t('रिव्यू', 'Reviews', 'Reviews');
  String get noReviewsYet => _t(
        'अभी कोई रिव्यू नहीं',
        'Abhi koi review nahi',
        'No reviews yet',
      );
  String get yourOffer => _t('आपका ऑफर', 'Aapka offer', 'Your offer');

  // —— Home / Explore ——
  String resultsForQuery(String query) => _t(
        '“$query” के परिणाम',
        '“$query” ke results',
        'Results for “$query”',
      );
  String showingCategoryProducts(String category) => _t(
        '$category के प्रोडक्ट दिख रहे हैं',
        '$category ke products dikha rahe hain',
        'Showing $category products',
      );
  String freshFindsFrom(String market) => _t(
        '$market से ताज़ा चुनिंदा',
        '$market se fresh finds',
        'Fresh finds from $market',
      );
  String get couldNotRefreshPullRetry => _t(
        'रिफ्रेश नहीं हुआ। दोबारा खींचकर कोशिश करें।',
        'Refresh nahi hua. Pull karke retry karo.',
        'Couldn’t refresh. Pull to retry.',
      );
  String get noLiveProductsYet => _t(
        'अभी कोई लाइव प्रोडक्ट नहीं',
        'Abhi koi live product nahi',
        'No live products yet',
      );
  String shoppingInMarket(String market) => _t(
        '$market में शॉपिंग',
        '$market mein shopping',
        'Shopping in $market',
      );
  String get comingSoon =>
      _t('जल्द आ रहा है', 'Coming soon', 'Coming soon');
  String marketComingSoonKeepAminabad(String market) {
    final short = market.split(',').first.trim();
    return _t(
      '$short जल्द आ रहा है — Aminabad चुना गया',
      '$short coming soon — Aminabad select ho gaya',
      '$short coming soon — Aminabad selected',
    );
  }
  String noResultsForQuery(String query) => _t(
        '“$query” के लिए कोई परिणाम नहीं',
        '“$query” ke liye koi result nahi',
        'No results for “$query”',
      );
  String noProductsInCategoryYet(String category) => _t(
        '$category में अभी कोई प्रोडक्ट नहीं',
        '$category mein abhi koi product nahi',
        'No products in $category yet',
      );
  String get checkConnectionTryAgain => _t(
        'कनेक्शन जाँचें और फिर कोशिश करें',
        'Connection check karke phir try karo',
        'Check your connection and try again',
      );
  String get tryAnotherKeywordOrClear => _t(
        'कोई और कीवर्ड आज़माएँ या सर्च साफ़ करें',
        'Koi aur keyword try karo ya search clear karo',
        'Try another keyword or clear the search',
      );
  String get productsOfflineUntilPlanActive => _t(
        'प्लान एक्टिव होने तक प्रोडक्ट ऑफ़लाइन हैं',
        'Plan active hone tak products offline hain',
        'Products are offline until the plan is active',
      );
  String get clearFilters =>
      _t('फ़िल्टर साफ़ करें', 'Filters clear karo', 'Clear filters');
  String get searchLaneCartProducts => _t(
        'Lane Cart प्रोडक्ट खोजें',
        'Lane Cart products search karo',
        'Search Lane Cart products',
      );
  String heritageFindsFrom(String market) => _t(
        '$market से विरासत चुनिंदा',
        '$market se heritage finds',
        'Heritage finds from $market',
      );
  String get promoImageComingSoon => _t(
        'प्रोमो इमेज जल्द आ रही है',
        'Promo image jaldi aa rahi hai',
        'Promo image coming soon',
      );
  String underBudgetTitle(String amount) => _t(
        '₹$amount से कम में',
        '₹$amount ke andar',
        'Under ₹$amount',
      );
  String get underBudgetSubtitle => _t(
        'बजट-फ्रेंडली चुनिंदा',
        'Budget-friendly picks',
        'Budget-friendly picks',
      );
  String get outOfStockBadge =>
      _t('स्टॉक खत्म', 'Out of stock', 'Out of stock');
  String get addShort => _t('जोड़ें', 'Add', 'Add');
  String deliveryMins(int mins) => _t(
        '$mins मिनट में डिलीवरी',
        '$mins min mein delivery',
        '$mins-min delivery',
      );
  String get fromTheLanes => _t('गलियों से', 'Galiyon se', 'From the lanes');
  String get loadingProducts =>
      _t('प्रोडक्ट लोड हो रहे हैं…', 'Products load ho rahe hain…', 'Loading products…');
  String get couldNotLoadProductsPullRetry => _t(
        'प्रोडक्ट लोड नहीं हुए। दोबारा खींचकर कोशिश करें।',
        'Products load nahi hue. Pull karke retry karo.',
        'Couldn’t load products. Pull to retry.',
      );
  String get exploreSearchHint => _t(
        'प्रोडक्ट, श्रेणी या दुकान खोजें',
        'Products, category ya shop search karo',
        'Search products, categories or shops',
      );
  String get browseByLane =>
      _t('गली के हिसाब से देखें', 'Lane ke hisab se browse karo', 'Browse by lane');
  String get pickCategoryToDigIn => _t(
        'शुरू करने के लिए श्रेणी चुनें',
        'Dig in karne ke liye category chuno',
        'Pick a category to dig in',
      );
  String showingCategory(String category) => _t(
        '$category दिख रहा है',
        '$category dikha rahe hain',
        'Showing $category',
      );
  String showingShop(String shop) => _t(
        '$shop दिख रहा है',
        '$shop dikha rahe hain',
        'Showing $shop',
      );
  String get shopsNearYou =>
      _t('आपके पास की दुकानें', 'Aapke paas ki shops', 'Shops near you');
  String browseByStoreIn(String market) => _t(
        '$market में दुकानों से देखें',
        '$market mein stores se browse karo',
        'Browse by store in $market',
      );
  String get nothingInLanesYet => _t(
        'गलियों में अभी कुछ नहीं',
        'Galiyon mein abhi kuch nahi',
        'Nothing in the lanes yet',
      );
  String get noCategoryPicksYet => _t(
        'अभी कोई श्रेणी चुनिंदा नहीं',
        'Abhi koi category picks nahi',
        'No category picks yet',
      );
  String get tryAnotherLaneSearchOrClear => _t(
        'कोई और लेन खोजें या साफ़ करें',
        'Koi aur lane search karo ya clear karo',
        'Try another lane search or clear',
      );
  String laneByLaneIn(String market) => _t(
        '$market में गली-गली',
        '$market mein lane-by-lane',
        'Lane by lane in $market',
      );
  String get recentlyViewed =>
      _t('हाल में देखा', 'Recently viewed', 'Recently viewed');
  String get recentlyViewedSubtitle => _t(
        'जहाँ छोड़ा वहीं से जारी रखें',
        'Jahan chhoda wahi se continue karo',
        'Pick up where you left off',
      );

  // —— Product ——
  String get productLinkUnavailable => _t(
        'प्रोडक्ट लिंक उपलब्ध नहीं',
        'Product link available nahi',
        'Product link unavailable',
      );
  String get productLinkCopied => _t(
        'प्रोडक्ट लिंक कॉपी हो गया',
        'Product link copy ho gaya',
        'Product link copied',
      );
  String get aboveAvgAddedToCart => _t(
        'चुनी कीमत — कार्ट में जोड़ा गया',
        'Selected price — cart mein add ho gaya',
        'Selected price — added to cart',
      );
  String get badgeApprovedOffer =>
      _t('अप्रूव्ड ऑफर', 'Approved offer', 'Approved offer');
  String get approvedOfferApplied => _t(
        'अप्रूव्ड ऑफर लागू हो गया',
        'Approved offer apply ho gaya',
        'Approved offer applied',
      );
  String get priceRequestsUnavailable => _t(
        'प्राइस रिक्वेस्ट उपलब्ध नहीं',
        'Price requests available nahi',
        'Price requests unavailable',
      );
  String get badgeBidPending =>
      _t('बिड पेंडिंग', 'Bid pending', 'Bid pending');
  String get offerSentAddedToCart => _t(
        'ऑफर भेजा — कार्ट में जोड़ा गया',
        'Offer bhej diya — cart mein add ho gaya',
        'Offer sent — added to cart',
      );
  String get couldNotSendPriceRequest => _t(
        'प्राइस रिक्वेस्ट नहीं भेजी जा सकी',
        'Price request nahi bhej paye',
        'Couldn’t send price request',
      );
  String approvedOfferActiveUntil(String time) => _t(
        'अप्रूव्ड ऑफर $time तक एक्टिव',
        'Approved offer $time tak active',
        'Approved offer active until $time',
      );
  String get approvedOfferActive24h => _t(
        'अप्रूव्ड ऑफर 24 घंटे तक एक्टिव',
        'Approved offer 24 ghante tak active',
        'Approved offer active for 24h',
      );
  String get defaultProductDescription => _t(
        'अमीनाबाद बाज़ार से चुनी हुई प्रामाणिक चीज़।',
        'Aminabad bazaar se selected authentic cheez.',
        'A handpicked authentic item from the Aminabad market.',
      );
  String similarInCategory(String category) => _t(
        '$category में मिलते-जुलते',
        '$category mein similar',
        'Similar in $category',
      );
  String get moreFromSameCategory => _t(
        'इसी श्रेणी से और',
        'Isi category se aur',
        'More from the same category',
      );
  String get requestPriceAndAdd => _t(
        'प्राइस रिक्वेस्ट करें और जोड़ें',
        'Price request karke add karo',
        'Request price & add',
      );
  String get bidChancesWarning => _t(
        'कम बिड के अप्रूव होने के चांस कम हैं',
        'Kam bid approve hone ke chances kam hain',
        'Lower bids have lower chances of approval',
      );
  String get instantCheckout =>
      _t('तुरंत चेकआउट', 'Instant checkout', 'Instant checkout');
  String get sendsARequest =>
      _t('एक रिक्वेस्ट भेजता है', 'Ek request bhejta hai', 'Sends a request');
  String get markerListed => _t('लिस्टेड', 'Listed', 'Listed');
  String get markerBelowAvg => _t('औसत से नीचे', 'Below avg', 'Below avg');
  String get markerAboveAvg => _t('औसत से ऊपर', 'Above avg', 'Above avg');
  String get minPriceLabel => _t('न्यूनतम', 'Min', 'Min');
  String get avgPriceLabel => _t('औसत', 'Avg', 'Avg');
  String get maxPriceLabel => _t('अधिकतम', 'Max', 'Max');
  String get whatCustomersSaying => _t(
        'ग्राहक क्या कह रहे हैं',
        'Customers kya keh rahe hain',
        'What customers are saying',
      );
  String get signInRequiredTitle =>
      _t('साइन इन ज़रूरी', 'Sign in zaroori hai', 'Sign in required');
  String get signInRequiredDefaultMessage => _t(
        'जारी रखने के लिए कृपया साइन इन करें।',
        'Continue karne ke liye sign in karo.',
        'Please sign in to continue.',
      );
  String get signInNow =>
      _t('अभी साइन इन करें', 'Abhi sign in karo', 'Sign in now');

  // —— Cart / Bid / Enquiry banners ——
  String get reviewYourOffer =>
      _t('अपना ऑफर देखें', 'Apna offer review karo', 'Review your offer');
  String get bidUnderReview => _t(
        'आपकी बिड समीक्षा में है',
        'Aapki bid review mein hai',
        'Your bid is under review',
      );
  String get offerApprovedBanner => _t(
        'आपका ऑफर अप्रूव हो गया!',
        'Aapka offer approve ho gaya!',
        'Your offer was approved!',
      );
  String get enquiryMatchedBanner => _t(
        'आपकी एन्क्वायरी मैच हो गई',
        'Aapki enquiry match ho gayi',
        'Your enquiry matched',
      );
  String get bidPendingBanner => _t(
        'आपकी बिड अप्रूवल का इंतज़ार कर रही है',
        'Aapki bid approval ka wait kar rahi hai',
        'Your bid is waiting for approval',
      );
  String get removeFromCart =>
      _t('कार्ट से हटाएँ', 'Cart se hatao', 'Remove from cart');

  // —— Payment / UPI / Success ——
  String get payWithUpi =>
      _t('UPI से भुगतान करें', 'UPI se pay karo', 'Pay with UPI');
  String get upiAppsHint => _t(
        'सिर्फ Google Pay से भुगतान करें',
        'Sirf Google Pay se pay karo',
        'Pay with Google Pay only',
      );
  String get payNow => _t('अभी भुगतान करें', 'Abhi pay karo', 'Pay now');
  String payAmount(String amount) => _t(
        '₹$amount भुगतान करें',
        '₹$amount pay karo',
        'Pay ₹$amount',
      );
  String get paymentSuccessful =>
      _t('भुगतान सफल', 'Payment successful', 'Payment successful');
  String get paymentFailed =>
      _t('भुगतान असफल', 'Payment fail ho gaya', 'Payment failed');
  String get orderConfirmed =>
      _t('ऑर्डर कन्फर्म हो गया', 'Order confirm ho gaya', 'Order confirmed');
  String get thankYouForOrder => _t(
        'ऑर्डर के लिए धन्यवाद!',
        'Order ke liye thank you!',
        'Thank you for your order!',
      );
  String get continueShopping => _t(
        'शॉपिंग जारी रखें',
        'Shopping continue karo',
        'Continue shopping',
      );
  String get viewOrder => _t('ऑर्डर देखें', 'Order dekho', 'View order');
  String orderIdLabel(String id) =>
      _t('ऑर्डर आईडी: $id', 'Order ID: $id', 'Order ID: $id');
  String get deliveryNextDay =>
      _t('डिलीवरी: उसी दिन', 'Delivery: same day', 'Delivery: same day');
  String get deliverTo =>
      _t('यहाँ डिलीवर करें', 'Yahan deliver karo', 'Deliver to');

  // —— Address sheet fields ——
  String get flatHouseNo =>
      _t('फ्लैट / मकान नंबर', 'Flat / house no', 'Flat / house no');
  String get areaStreet => _t('एरिया / गली', 'Area / street', 'Area / street');
  String get landmarkOptional =>
      _t('लैंडमार्क (वैकल्पिक)', 'Landmark (optional)', 'Landmark (optional)');
  String get city => _t('शहर', 'City', 'City');
  String get pincode => _t('पिनकोड', 'Pincode', 'Pincode');
  String get addressLabelField =>
      _t('पता लेबल', 'Address label', 'Address label');
  String get setAsDefault =>
      _t('डिफ़ॉल्ट सेट करें', 'Default set karo', 'Set as default');
  String get addressSaved =>
      _t('पता सेव हो गया', 'Address save ho gaya', 'Address saved');
  String get addressDeleted =>
      _t('पता हटा दिया गया', 'Address delete ho gaya', 'Address deleted');

  // —— Enquiry ——
  String get enquiryTitle =>
      _t('प्रोडक्ट एन्क्वायरी', 'Product Enquiry', 'Product Enquiry');
  String get enquiryIntro => _t(
        'जो चाहिए उसकी फोटो अपलोड करें, हम बाज़ार में खोजेंगे।',
        'Jo chahiye uski photo upload karo, hum market mein dhundhenge.',
        'Upload a photo of what you need and we’ll search the market.',
      );
  String get newEnquiry => _t('नई एन्क्वायरी', 'Nayi enquiry', 'New enquiry');
  String get addPhoto => _t('फोटो जोड़ें', 'Photo add karo', 'Add photo');
  String get addPhotos => _t('फोटो जोड़ें', 'Photos add karo', 'Add photos');
  String get takePhoto => _t('फोटो लें', 'Photo lo', 'Take photo');
  String get chooseFromGallery => _t(
        'गैलरी से चुनें',
        'Gallery se choose karo',
        'Choose from gallery',
      );
  String get removePhoto => _t('फोटो हटाएँ', 'Photo hatao', 'Remove photo');
  String get photoRequired => _t(
        'कम से कम एक फोटो ज़रूरी है',
        'Kam se kam ek photo zaroori hai',
        'At least one photo is required',
      );
  String get productNameLabel =>
      _t('प्रोडक्ट का नाम', 'Product name', 'Product name');
  String get describeWhatYouNeed => _t(
        'जो चाहिए वो बताएँ',
        'Jo chahiye wo batao',
        'Describe what you need',
      );
  String get budgetOptional =>
      _t('बजट (वैकल्पिक)', 'Budget (optional)', 'Budget (optional)');
  String get quantityOptional =>
      _t('मात्रा (वैकल्पिक)', 'Quantity (optional)', 'Quantity (optional)');
  String get submitEnquiry =>
      _t('एन्क्वायरी भेजें', 'Enquiry bhejo', 'Submit enquiry');
  String get enquirySubmitted => _t(
        'एन्क्वायरी भेज दी गई',
        'Enquiry bhej di gayi',
        'Enquiry submitted',
      );
  String get enquirySubmittedHint => _t(
        'हम बाज़ार में खोजकर जल्द अपडेट देंगे।',
        'Hum market mein dhundhkar jaldi update denge.',
        'We’ll search the market and update you soon.',
      );
  String get noEnquiriesYet => _t(
        'अभी कोई एन्क्वायरी नहीं',
        'Abhi koi enquiry nahi',
        'No enquiries yet',
      );
  String get noEnquiriesHint => _t(
        'जो चाहिए उसकी फोटो अपलोड करके शुरू करें।',
        'Jo chahiye uski photo upload karke shuru karo.',
        'Start by uploading a photo of what you need.',
      );
  String get enquiryDetails =>
      _t('एन्क्वायरी विवरण', 'Enquiry details', 'Enquiry details');
  String get trackEnquiry =>
      _t('एन्क्वायरी ट्रैक करें', 'Enquiry track karo', 'Track enquiry');
  String get requestToOrder =>
      _t('ऑर्डर के लिए रिक्वेस्ट करें', 'Request to order', 'Request to order');
  String get howItWorks =>
      _t('यह कैसे काम करता है', 'Ye kaise kaam karta hai', 'How it works');
  String get howItWorksStep1 => _t(
        'जो चाहिए उसकी फोटो अपलोड करें',
        'Jo chahiye uski photo upload karo',
        'Upload a photo of what you need',
      );
  String get howItWorksStep2 => _t(
        'हम बाज़ार की दुकानों में खोजते हैं',
        'Hum market ki shops mein dhundhte hain',
        'We search shops in the market',
      );
  String get howItWorksStep3 => _t(
        'मैच मिलने पर ऑर्डर की रिक्वेस्ट करें',
        'Match milne pe order request karo',
        'Request to order when it matches',
      );

  // —— Auth / Profile validation ——
  String get enterMobile =>
      _t('मोबाइल नंबर दर्ज करें', 'Mobile number daalo', 'Enter mobile number');
  String get enterValidMobile => _t(
        'मान्य 10 अंकों का मोबाइल दर्ज करें',
        'Valid 10-digit mobile daalo',
        'Enter a valid 10-digit mobile',
      );
  String get enterName =>
      _t('अपना नाम दर्ज करें', 'Apna naam daalo', 'Enter your name');
  String get passwordTooShort => _t(
        'पासवर्ड कम से कम 6 अक्षर का हो',
        'Password kam se kam 6 characters ka ho',
        'Password must be at least 6 characters',
      );
  String get passwordsDontMatch => _t(
        'पासवर्ड मेल नहीं खाते',
        'Passwords match nahi ho rahe',
        'Passwords don’t match',
      );
  String get enterValidEmail => _t(
        'मान्य ईमेल दर्ज करें',
        'Valid email daalo',
        'Enter a valid email',
      );
  String get fieldRequired => _t(
        'यह फ़ील्ड ज़रूरी है',
        'Ye field zaroori hai',
        'This field is required',
      );
  String get currentPassword =>
      _t('वर्तमान पासवर्ड', 'Current password', 'Current password');
  String get newPassword => _t('नया पासवर्ड', 'New password', 'New password');
  String get passwordChanged =>
      _t('पासवर्ड बदल गया', 'Password change ho gaya', 'Password changed');
  String get couldNotChangePassword => _t(
        'पासवर्ड नहीं बदला जा सका',
        'Password change nahi ho paya',
        'Couldn’t change password',
      );

  // —— Status labels (orders) ——
  String get orderStatusPlaced =>
      _t('ऑर्डर लग गया', 'Order placed', 'Order placed');
  String get orderStatusConfirming =>
      _t('ऑर्डर पैक हो रहा है', 'Order pack ho raha hai', 'Order is being packed');
  String get orderStatusOutForDelivery =>
      _t('डिलीवरी के लिए निकला', 'Out for delivery', 'Out for delivery');
  String get orderStatusDelivered =>
      _t('डिलीवर हो गया', 'Delivered', 'Delivered');
  String get orderStatusCancelled =>
      _t('ऑर्डर रद्द', 'Order cancelled', 'Order cancelled');
  String get trackOrderTitle =>
      _t('ऑर्डर ट्रैक', 'Track order', 'Track order');
  String get returnOrExchange =>
      _t('रिटर्न / एक्सचेंज', 'Return / Exchange', 'Return / Exchange');
  String get orderLabel => _t('ऑर्डर', 'Order', 'Order');
  String get returnPolicyDamagedOnly => _t(
        'डिलीवरी के 30 मिनट के अंदर, सिर्फ damaged प्रोडक्ट। Exchange तभी जब उसी दुकान पर similar product stock में हो; नहीं तो return + refund।',
        'Delivery ke 30 minute ke andar, sirf damaged product. Exchange tabhi jab usi shop pe similar product stock mein ho; nahi toh return + refund.',
        'Within 30 minutes of delivery, damaged products only. Exchange if the same shop has a similar in-stock product; otherwise return with refund.',
      );
  String get selectDamagedProducts => _t(
        'Damaged प्रोडक्ट चुनें',
        'Damaged products choose karo',
        'Select damaged products',
      );
  String get selectProductsToReturn => _t(
        'कम से कम एक प्रोडक्ट चुनें',
        'Kam se kam ek product choose karo',
        'Select at least one product',
      );
  String get systemChoseExchange => _t(
        'System: Exchange — उसी दुकान पर similar product उपलब्ध है।',
        'System: Exchange — usi shop pe similar product available hai.',
        'System chose Exchange — a similar product is available from the same shop.',
      );
  String get systemChoseRefund => _t(
        'System: Return + Refund — similar product stock में नहीं मिला।',
        'System: Return + Refund — similar product stock mein nahi mila.',
        'System chose Return + Refund — no similar in-stock product found.',
      );
  String get chooseExchangeProduct => _t(
        'Exchange के लिए प्रोडक्ट चुनें',
        'Exchange ke liye product choose karo',
        'Choose product for exchange',
      );
  String get optionalNote =>
      _t('नोट (वैकल्पिक)', 'Note (optional)', 'Note (optional)');
  String get describeDamageHint => _t(
        'Damage briefly describe karein…',
        'Damage briefly describe karein…',
        'Briefly describe the damage…',
      );
  String get submitExchangeRequest => _t(
        'Exchange request भेजें',
        'Exchange request bhejo',
        'Submit exchange request',
      );
  String get submitRefundRequest => _t(
        'Return + refund request भेजें',
        'Return + refund request bhejo',
        'Submit return + refund request',
      );
  String exchangeRequestSubmitted(String id) => _t(
        'Exchange request भेज दी गई · $id',
        'Exchange request bhej di gayi · $id',
        'Exchange request submitted · $id',
      );
  String refundRequestSubmitted(String id) => _t(
        'Refund request भेज दी गई · $id',
        'Refund request bhej di gayi · $id',
        'Refund request submitted · $id',
      );
  String get returnAlreadyOpen => _t(
        'इस ऑर्डर पर return request पहले से खुली है।',
        'Is order pe return request pehle se khuli hai.',
        'A return request is already open for this order.',
      );
  String get returnNotAvailable => _t(
        'Return / exchange अभी उपलब्ध नहीं।',
        'Return / exchange abhi available nahi.',
        'Return / exchange is not available right now.',
      );
  String get exchangePossibleForItem => _t(
        'Exchange possible (similar stock)',
        'Exchange possible (similar stock)',
        'Exchange possible (similar stock)',
      );
  String get refundOnlyForItem => _t(
        'Return + refund (no similar stock)',
        'Return + refund (no similar stock)',
        'Return + refund (no similar stock)',
      );
  String get requestReturnExchange => _t(
        'Return / Exchange माँगें',
        'Return / Exchange maango',
        'Request return / exchange',
      );
  String get returnExchangePolicyTitle =>
      _t('Return & exchange', 'Return & exchange', 'Return & exchange');
  String get returnExchangePolicyBody => _t(
        'डिलीवरी के 30 मिनट के अंदर, सिर्फ damaged प्रोडक्ट। उसी दुकान पर similar stock हो तो exchange; नहीं तो return + refund। 30 मिनट बाद विकल्प बंद।',
        'Delivery ke 30 minute ke andar, sirf damaged product. Usi shop pe similar stock ho toh exchange; nahi toh return + refund. 30 minute ke baad option band.',
        'Within 30 minutes of delivery, damaged products only. Exchange if the same shop has similar stock; otherwise return with refund. Option closes after 30 minutes.',
      );
  String get orderTrackingSubtitle => _t(
        'लाइव स्टेटस यहाँ अपडेट होता है',
        'Live status yahan update hota hai',
        'Live status updates here',
      );
  String get trackStepInProgress =>
      _t('चल रहा है…', 'Chal raha hai…', 'In progress…');
  String get orderNotFoundRetry => _t(
        'ऑर्डर नहीं मिला। पुल करके रीफ़्रेश करें।',
        'Order nahi mila. Pull karke refresh karo.',
        'Order not found. Pull to refresh.',
      );
  String get paymentVerificationPending => _t(
        'पेमेंट वेरिफिकेशन पेंडिंग — Lane Cart जल्द कन्फर्म करेगा',
        'Payment verification pending — Lane Cart jald confirm karega',
        'Payment verification pending — Lane Cart will confirm soon',
      );
  String get orderCancelledByAdmin =>
      _t('ऑर्डर रद्द कर दिया गया', 'Order cancel kar diya gaya', 'Order cancelled');
  String adminCancelNote(String note) => _t(
        'नोट: $note',
        'Note: $note',
        'Note: $note',
      );
  String get continueAfterUpiTitle =>
      _t('जारी रखें', 'Continue', 'Continue');
  String upiPaymentNotConfirmedHint(String appName) => _t(
        'पेमेंट कन्फर्म नहीं हुआ। तैयार होने पर $appName फिर खोलें।',
        'Payment confirm nahi hua. Ready hone par $appName phir kholo.',
        'Payment not confirmed. Open $appName again when ready.',
      );
  String continueAfterUpiBody(
    String amount,
    String merchant,
    String appName,
  ) =>
      _t(
        'अगर आपने $appName में $merchant को ₹$amount भुगतान कर दिया है, Continue दबाएँ। '
            'आपकी रिक्वेस्ट (UPI ID सहित) Lane Cart को चली जाएगी। पेमेंट वेरिफाई होने तक ट्रैक में सिर्फ Order placed दिखेगा।',
        'Agar aapne $appName mein $merchant ko ₹$amount pay kar diya hai, Continue dabao. '
            'Aapki request (UPI ID ke saath) Lane Cart ko chali jayegi. Payment verify hone tak track mein sirf Order placed dikhega.',
        'If you paid ₹$amount to $merchant in $appName, tap Continue. '
            'Your request (with UPI ID) goes to Lane Cart. Until payment is verified, track will show Order placed only.',
      );
  String get upiOrderRequestSubmitted => _t(
        'रिक्वेस्ट भेज दी गई',
        'Request bhej di gayi',
        'Request submitted',
      );
  String get upiOrderRequestSubmittedHint => _t(
        'Lane Cart आपकी UPI ID से पेमेंट चेक करेगा। तब तक My Orders में Order placed दिखेगा।',
        'Lane Cart aapki UPI ID se payment check karega. Tab tak My Orders mein Order placed dikhega.',
        'Lane Cart will verify payment using your UPI ID. Until then My Orders shows Order placed.',
      );
  String get trackStepPlaced =>
      _t('ऑर्डर लग गया', 'Order placed', 'Order placed');
  String get trackStepPacking =>
      _t('ऑर्डर पैक हो रहा है', 'Order pack ho raha hai', 'Order is being packed');
  String get trackStepOutForDelivery =>
      _t('आउट फॉर डिलीवरी', 'Out for delivery', 'Out for delivery');
  String get trackStepDelivered =>
      _t('डिलीवर हो गया', 'Delivered', 'Delivered');
  String get trackStepCancelled =>
      _t('ऑर्डर रद्द', 'Order cancelled', 'Order cancelled');
  String get viewOrderTracking =>
      _t('ट्रैक देखें', 'Track dekho', 'Track order');
  String get contactSupportForQueries => _t(
        'किसी भी सवाल के लिए सपोर्ट से संपर्क करें',
        'Kisi bhi query ke liye support contact karo',
        'Contact support for any queries',
      );
  String get contactSupportCta =>
      _t('सपोर्ट से संपर्क करें', 'Support se contact karo', 'Contact support');

  // —— Status labels (enquiry) ——
  String get enquiryStatusPending =>
      _t('पेंडिंग', 'Pending', 'Pending');
  String get enquiryStatusSearching =>
      _t('खोज रहे हैं', 'Search ho rahi hai', 'Searching');
  String get enquiryStatusMatched =>
      _t('मैच हो गया', 'Matched', 'Matched');
  String get enquiryStatusClosed => _t('बंद', 'Closed', 'Closed');

  // —— Payment method titles / subtitles ——
  String get codTitle =>
      _t('कैश ऑन डिलीवरी', 'Cash on Delivery', 'Cash on Delivery');
  String get codSubtitle => _t(
        'डिलीवरी के समय भुगतान करें',
        'Delivery ke time pay karo',
        'Pay when it arrives',
      );
  String get upiTitle => _t('UPI से भुगतान', 'UPI se pay', 'Pay via UPI');
  String get upiSubtitle => _t(
        'Google Pay — Lane Cart पेमेंट वेरिफाई करेगा',
        'Google Pay — Lane Cart payment verify karega',
        'Google Pay — Lane Cart verifies payment',
      );

  // —— Place type / shop tags ——
  String get placeTypeHome => _t('घर', 'Home', 'Home');
  String get placeTypeWork => _t('काम', 'Work', 'Work');
  String get placeTypeOther => _t('अन्य', 'Other', 'Other');
  String get shopTagNew => _t('नया', 'New', 'New');
  String get shopTagOpen => _t('खुला', 'Open', 'Open');

  // —— Cart screen (bids / enquiry / checkout) ——
  String get enquiryOrderApprovedPlaceNow => _t(
        'एन्क्वायरी ऑर्डर अप्रूव हो गया! अब आप ऑर्डर कर सकते हैं।',
        'Enquiry order approve ho gaya! Ab order place kar sakte ho.',
        'Enquiry order approved! You can place your order now.',
      );
  String priceOfferApprovedFor(String name) => _t(
        '$name के लिए प्राइस ऑफर अप्रूव हो गया। आप ऑर्डर कर सकते हैं।',
        '$name ke liye price offer approve ho gaya. Order place kar sakte ho.',
        'Price offer approved for $name. You can place your order.',
      );
  String bidsNotApprovedFor(String name) => _t(
        '"$name" के लिए 3 बिड अप्रूव नहीं हुई। इसे कार्ट से हटाएँ, या "औसत कीमत पर खरीदें" टैप करें — फिर पूरा कार्ट ऑर्डर हो सकेगा।',
        '"$name" ke 3 bids approve nahi hui. Cart se hatao, ya "Buy on average price as listed" tap karo — phir pura cart order ho sakega.',
        '3 bids were not approved for "$name". Delete it from cart, or tap '
            '"Buy on average price as listed" on that item — then the whole '
            'cart can be ordered.',
      );
  String waitingPriceApprovalFor(String name) => _t(
        '"$name" पर प्राइस अप्रूवल का इंतज़ार है। Lane Cart के ऑफर स्वीकार करने के बाद ऑर्डर करें (या प्रोडक्ट अपडेट/हटाएँ)।',
        '"$name" pe price approval ka wait hai. Lane Cart offer accept karne ke baad order karo (ya product update/remove karo).',
        'Waiting for price approval on "$name". Place order unlocks after '
            'Lane Cart accepts the offer (or update / remove that product '
            'from cart).',
      );
  String get updateBidOrBuyListed => _t(
        'अपनी बिड अपडेट करें या लिस्टेड कीमत पर खरीदें।',
        'Apni bid update karo ya listed price pe buy karo.',
        'Update your bid or buy at listed price.',
      );
  String get useRequestToOrderBeforeCheckout => _t(
        'चेकआउट से पहले एन्क्वायरी ट्रैक स्क्रीन पर Request to order का उपयोग करें।',
        'Checkout se pehle enquiry track screen pe Request to order use karo.',
        'Use Request to order on the enquiry track screen before checkout.',
      );
  String get enquiryOrderWaitingApprovalPlaceAfter => _t(
        'एन्क्वायरी ऑर्डर Lane Cart एडमिन अप्रूवल का इंतज़ार कर रहा है। अप्रूवल के बाद ऑर्डर करें।',
        'Enquiry order Lane Cart admin approval ka wait kar raha hai. Approval ke baad order karo.',
        'Enquiry order is waiting for Lane Cart admin approval. You can '
            'place this order after approval.',
      );
  String get cartEmptyAddBeforeOrder => _t(
        'आपकी कार्ट खाली है। ऑर्डर करने से पहले प्रोडक्ट जोड़ें।',
        'Cart khali hai. Order karne se pehle products add karo.',
        'Your cart is empty. Add products before placing an order.',
      );
  String get saveValidMobileBeforeOrder => _t(
        'ऑर्डर करने से पहले Sign in में मान्य 10 अंकों का मोबाइल सेव करें।',
        'Order se pehle Sign in mein valid 10-digit mobile save karo.',
        'Save a valid 10-digit mobile under Sign in before placing an order.',
      );
  String get enquiryMatchLabel => _t('एन्क्वायरी मैच', 'Enquiry match', 'Enquiry match');
  String get enquiryApprovedLabel =>
      _t('एन्क्वायरी · अप्रूव्ड', 'Enquiry · Approved', 'Enquiry · Approved');
  String get enquiryPendingApprovalLabel => _t(
        'एन्क्वायरी · अप्रूवल पेंडिंग',
        'Enquiry · Pending approval',
        'Enquiry · Pending approval',
      );
  String bidWaitingApprovalLine(String requestNumber) => _t(
        '$requestNumber · अप्रूवल का इंतज़ार',
        '$requestNumber · Waiting approval',
        '$requestNumber · Waiting approval',
      );
  String bidApprovedWithPriceLine(String requestNumber, String price) => _t(
        '$requestNumber · अप्रूव्ड ₹$price (24 घंटे)',
        '$requestNumber · Approved ₹$price (24h)',
        '$requestNumber · Approved ₹$price (24h)',
      );
  String bidApprovedLine(String requestNumber) => _t(
        '$requestNumber · अप्रूव्ड',
        '$requestNumber · Approved',
        '$requestNumber · Approved',
      );
  String bidAverageListedLine(String requestNumber) => _t(
        '$requestNumber · औसत लिस्टेड',
        '$requestNumber · Average listed',
        '$requestNumber · Average listed',
      );
  String bidDeclinedActionNeededLine(String requestNumber) => _t(
        '$requestNumber · 3 बार अस्वीकृत — कार्रवाई ज़रूरी',
        '$requestNumber · 3 declines — action needed',
        '$requestNumber · 3 declines — action needed',
      );
  String bidNotApprovedLeftLine(String requestNumber, int left) => _t(
        '$requestNumber · अप्रूव नहीं हुआ · $left बचे',
        '$requestNumber · Not approved · $left left',
        '$requestNumber · Not approved · $left left',
      );
  String get priceBidBlockingCheckoutBanner => _t(
        'एक प्राइस बिड अभी भी चेकआउट को ब्लॉक कर रही है। अगर 3 बिड अप्रूव नहीं हुई, तो वह प्रोडक्ट हटाएँ या "औसत कीमत पर खरीदें" टैप करें — या अप्रूवल का इंतज़ार करें / ऑफर अपडेट करें। जब तक यह ठीक न हो, बाकी कार्ट आइटम ऑर्डर नहीं हो सकते।',
        'Ek price bid abhi bhi checkout block kar rahi hai. Agar 3 bids approve nahi hui, to wo product hatao ya "Buy on average price as listed" tap karo — ya approval ka wait karo / offer update karo. Jab tak ye clear na ho, baaki cart items order nahi ho sakte.',
        'A price bid is still blocking checkout. If 3 bids were not '
            'approved, delete that product or tap "Buy on average price as '
            'listed" — otherwise wait for approval / update the offer. '
            'Other cart items cannot be ordered until this is cleared.',
      );
  String get enquiryOrderAutoRefreshHint => _t(
        'एन्क्वायरी ऑर्डर एडमिन अप्रूवल का इंतज़ार कर रहा है। यह स्क्रीन खुद रिफ्रेश होती है — अप्रूवल के बाद ऑर्डर करें।',
        'Enquiry order admin approval ka wait kar raha hai. Ye screen khud refresh hoti hai — approval ke baad order karo.',
        'Enquiry order is waiting for admin approval. This screen refreshes '
            'automatically — you can place the order after approval.',
      );
  String get enquiryProductWaitingApprovalHint => _t(
        'कार्ट में एन्क्वायरी प्रोडक्ट Lane Cart एडमिन अप्रूवल का इंतज़ार कर रहा है। अप्रूवल के बाद ऑर्डर करें।',
        'Cart mein enquiry product Lane Cart admin approval ka wait kar raha hai. Approval ke baad order karo.',
        'Enquiry product in cart is waiting for Lane Cart admin approval. '
            'You can place this order after approval.',
      );
  String billingSetToAverageListed(String price) => _t(
        'बिलिंग औसत लिस्टेड ₹$price पर सेट। अब आप ऑर्डर कर सकते हैं।',
        'Billing average listed ₹$price pe set. Ab order place kar sakte ho.',
        'Billing set to average listed ₹$price. You can place the order now.',
      );
  String aboveAveragePriceSetDirectOrder(String price) => _t(
        '₹$price सेट — कोई एडमिन रिक्वेस्ट नहीं। आप ऑर्डर कर सकते हैं।',
        '₹$price set — koi admin request nahi. Order place kar sakte ho.',
        '₹$price set — no admin request. You can place the order.',
      );
  String bidUpdatedLine(String requestNumber, int attempt, int max) => _t(
        '$requestNumber अपडेट हुआ · बिड $attempt/$max',
        '$requestNumber updated · Bid $attempt/$max',
        '$requestNumber updated · Bid $attempt/$max',
      );
  String approvedReorder24hNoBid(String price) => _t(
        'अप्रूव्ड ₹$price — 24 घंटे तक इस कीमत पर बिना बिड फिर से ऑर्डर करें।',
        'Approved ₹$price — 24h tak isi price pe bina bid dobara order karo.',
        'Approved ₹$price — reorder at this price for 24h without bidding.',
      );
  String offerApprovedAtPrice(String price) => _t(
        '₹$price पर ऑफर अप्रूव्ड',
        '₹$price pe offer approved',
        'Offer approved at ₹$price',
      );
  String get cartBlockedUntilDeleteOrBuyListed => _t(
        'जब तक आप यह प्रोडक्ट न हटाएँ या लिस्टेड कीमत पर न खरीदें, कार्ट ऑर्डर ब्लॉक रहेगा।',
        'Jab tak ye product hatao ya listed price pe buy karo, cart order blocked rahega.',
        'Cart order stays blocked until you delete this product or buy at listed price.',
      );
  String get buyOnAverageListedPrice => _t(
        'औसत लिस्टेड कीमत पर खरीदें',
        'Average listed price pe buy karo',
        'Buy on average price as listed',
      );
  String get yourPriceLabel =>
      _t('आपकी कीमत', 'Aapki price', 'Your price');
  String chancesRemaining(int n) =>
      _t('$n मौके', '$n chances', '$n chances');
  String bidRequestLeftLine(String requestNumber, int left) => _t(
        '$requestNumber · $left बचे',
        '$requestNumber · $left left',
        '$requestNumber · $left left',
      );
  String avgPriceValue(String price) =>
      _t('औसत ₹$price', 'Avg ₹$price', 'Avg ₹$price');
  String get setPriceDirectOrder => _t(
        'कीमत सेट करें · डायरेक्ट ऑर्डर',
        'Price set karo · direct order',
        'Set price · direct order',
      );
  String get useListedLabel =>
      _t('लिस्टेड इस्तेमाल करें', 'Listed use karo', 'Use listed');
  String get sendOfferLabel =>
      _t('ऑफर भेजें', 'Offer bhejo', 'Send offer');
  String get cancelBidListedLabel => _t(
        'बिड रद्द करें · लिस्टेड',
        'Bid cancel karo · listed',
        'Cancel bid · listed',
      );
  String get updateOfferLabel =>
      _t('ऑफर अपडेट करें', 'Offer update karo', 'Update offer');
  String get buyAtListedLabel =>
      _t('लिस्टेड पर खरीदें', 'Listed pe buy karo', 'Buy at listed');
  String get rebidLabel => _t('फिर से बिड करें', 'Rebid karo', 'Rebid');
  String get checkoutBlockedUntilApproval => _t(
        'अप्रूवल तक चेकआउट ब्लॉक है।',
        'Approval tak checkout blocked hai.',
        'Checkout is blocked until approval.',
      );

  // —— Cart payment / UPI screens (added) ——
  String get chooseUpiAppAndSend => _t(
        'Google Pay चुनें, UPI ID डालें और पेमेंट भेजें',
        'Google Pay choose karo, UPI ID daalo aur payment bhejo',
        'Select Google Pay, enter UPI ID and send payment',
      );
  String get upiPaymentFailedTryAgain => _t(
        'UPI भुगतान असफल। फिर कोशिश करें या कैश ऑन डिलीवरी चुनें।',
        'UPI payment fail ho gaya. Phir try karo ya Cash on Delivery use karo.',
        'UPI payment failed. Try again or use Cash on Delivery.',
      );
  String get passwordChangedSignInAgain => _t(
        'आपका पासवर्ड बदल गया है। ऑर्डर करने के लिए फिर साइन इन करें।',
        'Aapka password change ho gaya hai. Order ke liye phir sign in karo.',
        'Your password was changed. Please sign in again to place the order.',
      );
  String get serverUnreachableRetryDev => _t(
        'सर्वर उपलब्ध नहीं है। Customers Backend पोर्ट 2100 पर शुरू करें और फिर कोशिश करें।',
        'Server reachable nahi hai. Customers Backend port 2100 pe start karo aur phir try karo.',
        'Server not reachable. Start Customers Backend on port 2100 and try again.',
      );
  String get couldNotPlaceOrderCheckConnection => _t(
        'ऑर्डर नहीं लग सका। कनेक्शन जाँचें और फिर कोशिश करें।',
        'Order place nahi ho paya. Connection check karo aur phir try karo.',
        'Could not place order. Check connection and try again.',
      );
  String get selectCodToPlaceOrder => _t(
        'ऑर्डर करने के लिए कैश ऑन डिलीवरी चुनें',
        'Order ke liye Cash on Delivery select karo',
        'Select Cash on delivery to place your order',
      );
  String willConfirmNextDayDeliveryIn(String brand, String market) => _t(
        '$brand $market में उसी दिन डिलीवरी कन्फर्म करेगा।',
        '$brand $market mein same-day delivery confirm karega.',
        '$brand will confirm same-day delivery in $market.',
      );
  String get selectAddressOrAddNew => _t(
        'डिलीवरी पता चुनें या नया जोड़ें।',
        'Delivery address select karo ya naya add karo.',
        'Select a delivery address or add a new one.',
      );
  String get addAnotherAddress =>
      _t('एक और पता जोड़ें', 'Ek aur address add karo', 'Add another address');
  String get chooseSavedAddressBack => _t(
        '← सेव किया पता चुनें',
        '← Saved address choose karo',
        '← Choose saved address',
      );
  String get addDeliveryAddressToContinue => _t(
        'जारी रखने के लिए डिलीवरी पता जोड़ें',
        'Continue ke liye delivery address add karo',
        'Add a delivery address to continue',
      );
  String get newAddressLabel =>
      _t('नया पता', 'Naya address', 'New address');
  String get houseNoStreetHint =>
      _t('मकान नंबर, गली', 'House no., street', 'House no., street');
  String get areaLocalityOptional => _t(
        'एरिया / इलाका (वैकल्पिक)',
        'Area / locality (optional)',
        'Area / locality (optional)',
      );
  String get selectUpiAppFirst =>
      _t('पहले UPI ऐप चुनें', 'Pehle UPI app choose karo', 'Select a UPI app first');
  String get upiPaymentFailedShort =>
      _t('UPI भुगतान असफल', 'UPI payment fail ho gaya', 'UPI payment failed');
  String orderNotPlacedCompletePaymentIn(String appName) => _t(
        'अभी ऑर्डर नहीं लगा। $appName में भुगतान पूरा करके Continue दबाएँ।',
        'Abhi order nahi laga. $appName mein payment complete karke Continue dabao.',
        'Order not placed yet. Finish payment in $appName, then tap Continue.',
      );
  String get placeYourOrderTitle =>
      _t('अपना ऑर्डर करें', 'Apna order place karo', 'Place your order');
  String finishPayingToMerchantIn(
    String amount,
    String merchant,
    String appName,
  ) =>
      _t(
        '$appName में $merchant को ₹$amount का भुगतान पूरा करें, फिर नीचे टैप करें। आपका ऑर्डर तुरंत लग जाएगा।',
        '$appName mein $merchant ko ₹$amount pay karke complete karo, phir neeche tap karo. Aapka order turant lag jayega.',
        'Finish paying ₹$amount to $merchant in $appName, then tap below. '
            'Your order will be placed right away.',
      );
  String get chooseUpiApp =>
      _t('Google Pay', 'Google Pay', 'Google Pay');
  String yourUpiIdFor(String appName) => _t(
        'आपकी UPI ID ($appName)',
        'Aapki UPI ID ($appName)',
        'Your UPI ID ($appName)',
      );
  String weOpenAppWithPayment(String appName, String amount) => _t(
        'हम $appName को Lane Cart के लिए ₹$amount के भुगतान के साथ खोलते हैं। आपकी UPI ID सेव है ताकि भुगतान मैच किया जा सके।',
        'Hum $appName ko Lane Cart ke liye ₹$amount payment ke saath kholte hain. Aapki UPI ID saved hai taaki payment match ho sake.',
        'We open $appName with a payment of ₹$amount to Lane Cart. Your UPI '
            'ID is saved so we can match the payment.',
      );
  String lastTxnLabel(String id) =>
      _t('आख़िरी ट्रांज़ैक्शन: $id', 'Last txn: $id', 'Last txn: $id');
  String get openingUpi =>
      _t('UPI खुल रहा है…', 'UPI open ho raha hai…', 'Opening UPI…');
  String scanUpiQrHint(String amount) => _t(
        'GPay se QR scan karo — amount ₹$amount pre-filled rahega.',
        'GPay se QR scan karo — amount ₹$amount pre-filled rahega.',
        'Scan this QR in Google Pay — amount ₹$amount is pre-filled.',
      );
  String get openGooglePay =>
      _t('Google Pay खोलें', 'Google Pay kholo', 'Open Google Pay');
  String get merchantUpiLabel =>
      _t('Shop UPI ID', 'Shop UPI ID', 'Shop UPI ID');
  String get upiIdCopied =>
      _t('UPI ID copy ho gayi', 'UPI ID copy ho gayi', 'UPI ID copied');
  String payAmountViaQr(String amount) => _t(
        'QR se ₹$amount pay karo',
        'QR se ₹$amount pay karo',
        'Pay $amount via QR',
      );
  String get scanAnyUpiAppHint => _t(
        'Kisi bhi UPI app se scan karke pay karo (GPay, PhonePe, Paytm)',
        'Kisi bhi UPI app se scan karke pay karo (GPay, PhonePe, Paytm)',
        'Scan to pay with any UPI app',
      );
  String get yourUpiIdForMatching => _t(
        'Aapki UPI ID (payment match ke liye)',
        'Aapki UPI ID (payment match ke liye)',
        'Your UPI ID (to match your payment)',
      );
  String get copyShopUpiId =>
      _t('Shop UPI copy karo', 'Shop UPI copy karo', 'Copy shop UPI ID');
  String paidViaQrContinue(String amount) => _t(
        'QR se pay ho gaya · ₹$amount · Order karo',
        'QR se pay ho gaya · ₹$amount · Order karo',
        'Paid via QR · ₹$amount · Place order',
      );
  String get confirmingPayment =>
      _t('Confirm ho raha hai…', 'Confirm ho raha hai…', 'Confirming…');
  String get dynamicQrAmountHint => _t(
        'Yeh QR static nahi hai — har order par cart total ke hisaab se naya QR banta hai. Amount change hui to QR bhi update ho jayega.',
        'Yeh QR static nahi hai — har order par cart total ke hisaab se naya QR banta hai. Amount change hui to QR bhi update ho jayega.',
        'This is not a fixed QR — it is regenerated for each order with your cart total. If the total changes, the QR updates too.',
      );
  String payExactAmount(String amount) => _t(
        'Scan karke exactly $amount pay karo',
        'Scan karke exactly $amount pay karo',
        'Scan and pay exactly $amount',
      );

  // —— Enquiry screen ——
  String get signInToEnquireMessage => _t(
        'Lane Cart को प्रोडक्ट एन्क्वायरी भेजने के लिए साइन इन करें।',
        'Lane Cart ko product enquiry bhejne ke liye sign in karo.',
        'Sign in to send a product enquiry to Lane Cart.',
      );
  String get couldNotOpenCameraTryGallery => _t(
        'कैमरा नहीं खुला। गैलरी आज़माएँ या Settings में परमिशन जाँचें।',
        'Camera nahi khula. Gallery try karo ya Settings mein permission check karo.',
        'Could not open camera. Try Gallery or check permissions in Settings.',
      );
  String get couldNotOpenGalleryTryCamera => _t(
        'गैलरी नहीं खुली। कैमरा आज़माएँ या Settings में परमिशन जाँचें।',
        'Gallery nahi khuli. Camera try karo ya Settings mein permission check karo.',
        'Could not open gallery. Try Camera or check permissions in Settings.',
      );
  String get addPhotoToContinue => _t(
        'जारी रखने के लिए प्रोडक्ट फोटो जोड़ें।',
        'Continue karne ke liye product photo add karo.',
        'Add a product photo to continue.',
      );
  String get addMoreDetailAtLeast10 => _t(
        'थोड़ी और जानकारी जोड़ें (कम से कम 10 अक्षर)।',
        'Thodi aur detail add karo (kam se kam 10 characters).',
        'Add a bit more detail (at least 10 characters).',
      );
  String get productEnquiryDefaultName =>
      _t('प्रोडक्ट एन्क्वायरी', 'Product enquiry', 'Product enquiry');
  String get couldNotSubmitEnquiryCheckConnection => _t(
        'एन्क्वायरी भेजी नहीं जा सकी। कनेक्शन जाँचें और फिर कोशिश करें।',
        'Enquiry submit nahi ho payi. Connection check karke phir try karo.',
        'Could not submit enquiry. Check connection and try again.',
      );
  String searchingInMarket(String market) => _t(
        '$market में खोज रहे हैं',
        '$market mein search kar rahe hain',
        'Searching in $market',
      );
  String get newRequestTitle => _t('नई रिक्वेस्ट', 'New request', 'New request');
  String get photoDetailsNextDayMatch => _t(
        'फोटो + जानकारी · मैच मिलने पर उसी दिन डिलीवरी',
        'Photo + details · same-day match when available',
        'Photo + details · same-day match when available',
      );
  String get uploadProductPhotoTitle => _t(
        'प्रोडक्ट फोटो अपलोड करें',
        'Product photo upload karo',
        'Upload product photo',
      );
  String get uploadPhotoRequiredHint => _t(
        'ज़रूरी — नीचे टैप करें; कैमरा/गैलरी सिर्फ़ enquiry फोटो के लिए इस्तेमाल होगी।',
        'Zaroori — neeche tap karo; camera/gallery sirf enquiry photo ke liye use hogi.',
        'Required — tap below; camera or gallery is used only for your enquiry photo.',
      );
  String get fillProductDetailsTitle => _t(
        'प्रोडक्ट की जानकारी भरें',
        'Product details fill karo',
        'Fill product details',
      );
  String get useTwoBoxesHint => _t(
        'नीचे दिए दो बॉक्स इस्तेमाल करें — नाम वैकल्पिक है, विवरण ज़रूरी है।',
        'Neeche diye do boxes use karo — naam optional hai, description zaroori hai.',
        'Use the two boxes below — name is optional, description is required.',
      );
  String get productNameHintExample =>
      _t('जैसे लखनवी चिकन कुर्ता', 'e.g. Lucknowi Chikan Kurta', 'e.g. Lucknowi Chikan Kurta');
  String get productNameHelperOptional => _t(
        'वैकल्पिक — आइटम का छोटा नाम',
        'Optional — item ka short naam',
        'Optional — short name of the item',
      );
  String get describeWhatYouNeedHint => _t(
        'रंग, साइज़, मैटीरियल, स्टाइल, मात्रा, बजट…',
        'Color, size, material, style, quantity, budget…',
        'Color, size, material, style, quantity, budget…',
      );
  String requiredMinCharsCount(int chars) => _t(
        'ज़रूरी — कम से कम 10 अक्षर ($chars/10)',
        'Zaroori — kam se kam 10 characters ($chars/10)',
        'Required — at least 10 characters ($chars/10)',
      );
  String get requiredDescribeWhatYouNeed => _t(
        'ज़रूरी — बताएँ आपको क्या चाहिए',
        'Zaroori — batao aapko kya chahiye',
        'Required — describe what you need',
      );
  String get searchingInLabel =>
      _t('खोज रहे हैं', 'Searching in', 'Searching in');
  String get submitEnquiryStepHint => _t(
        'हम आपके बाज़ार में खोजेंगे और Your requests में अपडेट देंगे।',
        'Hum aapke market mein dhundhenge aur Your requests mein update denge.',
        'We will search your market and update you under Your requests.',
      );
  String get addPhotoToContinueShort => _t(
        'जारी रखने के लिए फोटो जोड़ें।',
        'Continue karne ke liye photo add karo.',
        'Add a photo to continue.',
      );
  String get addMoreDetail10Plus => _t(
        'थोड़ी और जानकारी जोड़ें (10+ अक्षर)।',
        'Thodi aur detail add karo (10+ characters).',
        'Add a bit more detail (10+ characters).',
      );
  String get yourRequestsTitle =>
      _t('आपकी रिक्वेस्ट', 'Your requests', 'Your requests');
  String get submittedEnquiriesAppearHere => _t(
        'भेजी गई एन्क्वायरी यहाँ दिखेंगी',
        'Submitted enquiries yahan appear hongi',
        'Submitted enquiries appear here',
      );
  String enquiryCountLabel(int n) => n == 1
      ? _t('1 एन्क्वायरी', '1 enquiry', '1 enquiry')
      : _t('$n एन्क्वायरी', '$n enquiries', '$n enquiries');
  String get submitPhotoRequestAboveHint => _t(
        'ऊपर फोटो रिक्वेस्ट भेजें, हम इसे यहाँ ट्रैक करेंगे।',
        'Upar photo request submit karo, hum yahan track karenge.',
        'Submit a photo request above and we’ll track it here.',
      );
  String backendUnreachableHint(String message) => _t(
        'Lane Cart सर्वर तक नहीं पहुँच पा रहे। अपने PC पर पोर्ट 2100 पर Customers Backend शुरू करें, फिर पुल-टू-रिफ्रेश करें।\n\n$message',
        'Lane Cart server tak nahi pahunch paye. Apne PC pe port 2100 pe Customers Backend start karo, phir pull-to-refresh karo.\n\n$message',
        'Cannot reach Lane Cart server. Start Customers Backend '
            'on port 2100 on your PC, then pull to refresh.\n\n$message',
      );
  String get howEnquiryWorksTitle =>
      _t('एन्क्वायरी कैसे काम करती है', 'How enquiry works', 'How enquiry works');
  String get followTheseStepsHint => _t(
        'Lane Cart को प्रोडक्ट रिक्वेस्ट भेजने के लिए ये स्टेप्स फॉलो करें।',
        'Lane Cart ko product request bhejne ke liye ye steps follow karo.',
        'Follow these steps to send a product request to Lane Cart.',
      );
  String get uploadPhotoGuideBody => _t(
        'आपको चाहिए वो आइटम की साफ फोटो जोड़ें — कैमरा या गैलरी से। पूरा प्रोडक्ट दिखाएँ ताकि दुकानें उसे आसानी से पहचान सकें।',
        'Camera ya gallery se item ki clear photo add karo. Full product dikhao taaki shops usse easily recognise kar sakein.',
        'Add a clear photo of the item you want — from camera or gallery. '
            'Show the full product so shops can recognise it easily.',
      );
  String get fillInDetailsTitle =>
      _t('जानकारी भरें', 'Fill in the details', 'Fill in the details');
  String get fillInDetailsBody => _t(
        '**Product name** (वैकल्पिक) में छोटा टाइटल लिखें — जैसे White Chikan Kurta.\n\n'
            '**What are you looking for?** (ज़रूरी) में रंग, साइज़, मैटीरियल, स्टाइल, मात्रा, या कोई खास नोट लिखें। कम से कम 10 अक्षर।',
        '**Product name** (optional) mein short title likho — e.g. White Chikan Kurta.\n\n'
            '**What are you looking for?** (required) mein colour, size, material, '
            'style, quantity, ya koi special note likho. Minimum 10 characters.',
        'In **Product name** (optional), write a short title — e.g. White Chikan Kurta.\n\n'
            'In **What are you looking for?** (required), write colour, size, material, '
            'style, quantity, or any special note. Minimum 10 characters.',
      );
  String get submitYourRequestTitle =>
      _t('अपनी रिक्वेस्ट भेजें', 'Submit your request', 'Submit your request');
  String submitYourRequestBody(String market) => _t(
        '**Submit enquiry** पर टैप करें। आपकी फोटो और जानकारी $market के लिए Lane Cart को भेजी जाएगी। भेजने के लिए साइन इन ज़रूरी है।',
        '**Submit enquiry** tap karo. Aapki photo aur details $market ke liye Lane Cart '
            'ko bhej di jayengi. Submit karne ke liye sign in zaroori hai.',
        'Tap **Submit enquiry**. Your photo and details are sent to Lane Cart '
            'for $market. You must be signed in to submit.',
      );
  String get weSearchMarketTitle =>
      _t('हम बाज़ार में खोजते हैं', 'We search the market', 'We search the market');
  String weSearchMarketBody(String market) => _t(
        'Lane Cart $market की लोकल दुकानों में जाँच करता है। स्टेटस अपडेट **Your requests** में दिखेंगे — Searching, Found, या Not found।',
        'Lane Cart $market ki local shops mein check karta hai. Status updates '
            '**Your requests** mein appear honge — Searching, Found, ya Not found.',
        'Lane Cart checks local shops in $market. Status updates appear '
            'under **Your requests** — Searching, Found, or Not found.',
      );
  String get ifFoundOrderDeliveryTitle => _t(
        'मिल जाने पर — ऑर्डर और डिलीवरी',
        'If found — order & delivery',
        'If found — order & delivery',
      );
  String get ifFoundOrderDeliveryBody => _t(
        'मैच मिलने पर, हम आपकी एन्क्वायरी पर प्राइस कन्फर्म करते हैं। आप एन्क्वायरी डिटेल्स स्क्रीन से **Request to order** कर सकते हैं। कन्फर्मेशन के बाद ऑर्डर **उसी दिन** डिलीवर होते हैं।',
        'Match milne pe, hum aapki enquiry pe price confirm karte hain. '
            'Aap enquiry details screen se **Request to order** kar sakte ho. '
            'Confirmation ke baad orders **same day** deliver hote hain.',
        'When a match is found, we confirm the price on your enquiry. '
            'You can **Request to order** from the enquiry details screen. '
            'Orders are delivered the **same day** after confirmation.',
      );
  String get signInToEnquireTitle =>
      _t('एन्क्वायरी करने के लिए साइन इन करें', 'Sign in to enquire', 'Sign in to enquire');
  String get signInToEnquireBody => _t(
        'ऊपर स्टेप्स देखें। फोटो अपलोड करने, जानकारी भरने और रिक्वेस्ट भेजने के लिए साइन इन करें।',
        'Upar steps dekho. Photo upload karne, details fill karne aur request '
            'submit karne ke liye sign in karo.',
        'See the steps above. Sign in to upload a photo, fill details, and submit your request.',
      );

  // —— Enquiry photo picker ——
  String get productPhotoLabel =>
      _t('प्रोडक्ट फोटो', 'Product photo', 'Product photo');
  String get clearPhotoHelpsMatchHint => _t(
        'साफ फोटो बाज़ार में सही आइटम मैच करने में मदद करती है।',
        'Clear photo market mein right piece match karne mein help karti hai.',
        'A clear photo helps us match the right piece in the market.',
      );
  String get enquiryPhotoPermissionHint => _t(
        'कैमरा या गैलरी की अनुमति सिर्फ़ enquiry फोटो अटैच करने के लिए माँगी जाती है — कोई GPS या अन्य एक्सेस नहीं।',
        'Camera ya gallery permission sirf enquiry photo attach karne ke liye maangi jaati hai — koi GPS ya aur access nahi.',
        'Camera or gallery permission is requested only to attach your enquiry photo — no GPS or other access.',
      );
  String get addAProductPhoto =>
      _t('प्रोडक्ट फोटो जोड़ें', 'Add a product photo', 'Add a product photo');
  String get requiredJpgOrPng =>
      _t('ज़रूरी · JPG या PNG', 'Required · JPG or PNG', 'Required · JPG or PNG');
  String get cameraPermissionDeniedHint => _t(
        'कैमरा परमिशन नहीं मिली। Settings में कैमरा अनुमति दें, या गैलरी चुनें।',
        'Camera permission denied. Settings mein camera allow karo, ya Gallery se pick karo.',
        'Camera permission denied. Allow camera in Settings, or pick from Gallery.',
      );
  String get photoAccessDeniedHint => _t(
        'फोटो एक्सेस नहीं मिला। Settings में फोटो अनुमति दें, या कैमरा इस्तेमाल करें।',
        'Photo access denied. Settings mein photos allow karo, ya Camera use karo.',
        'Photo access denied. Allow photos in Settings, or use Camera.',
      );
  String get noCameraFoundHint => _t(
        'इस डिवाइस पर कैमरा नहीं मिला। कृपया गैलरी इस्तेमाल करें।',
        'Is device pe camera nahi mila. Please Gallery use karo.',
        'No camera found on this device. Please use Gallery instead.',
      );
  String get couldNotOpenCameraCheckPermissions => _t(
        'कैमरा नहीं खुला। गैलरी आज़माएँ या Settings में ऐप परमिशन जाँचें।',
        'Camera nahi khula. Gallery try karo ya Settings mein app permissions check karo.',
        'Could not open camera. Try Gallery or check app permissions in Settings.',
      );
  String get couldNotOpenGalleryCheckPermissions => _t(
        'गैलरी नहीं खुली। कैमरा आज़माएँ या Settings में ऐप परमिशन जाँचें।',
        'Gallery nahi khuli. Camera try karo ya Settings mein app permissions check karo.',
        'Could not open gallery. Try Camera or check app permissions in Settings.',
      );

  // —— Enquiry details screen ——
  String get orderRequestApprovedTapPlaceOrder => _t(
        'ऑर्डर रिक्वेस्ट अप्रूव हो गई! कार्ट में जोड़ने और भुगतान के लिए Place order टैप करें।',
        'Order request approve ho gayi! Cart mein add karke pay karne ke liye Place order tap karo.',
        'Order request approved! Tap Place order to add to cart and pay.',
      );
  String get productFoundPriceConfirmed => _t(
        'प्रोडक्ट मिल गया! प्राइस कन्फर्म — आप ऑर्डर के लिए रिक्वेस्ट कर सकते हैं।',
        'Product mil gaya! Price confirm — aap order request kar sakte ho.',
        'Product found! Price confirmed — you can request to order.',
      );
  String get productFoundInMarket => _t(
        'प्रोडक्ट बाज़ार में मिल गया।',
        'Product market mein mil gaya.',
        'Product found in the market.',
      );
  String get productNotFoundUpdate => _t(
        'अपडेट: हमें बाज़ार में यह प्रोडक्ट नहीं मिला।',
        'Update: hume market mein ye product nahi mila.',
        'Update: we could not find this product in the market.',
      );
  String get orderRequestSentWaitingApproval => _t(
        'ऑर्डर रिक्वेस्ट Lane Cart को भेज दी गई। एडमिन अप्रूवल का इंतज़ार है।',
        'Order request Lane Cart ko bhej di gayi. Admin approval ka wait hai.',
        'Order request sent to Lane Cart. Waiting for admin approval.',
      );
  String get couldNotRequestOrder => _t(
        'ऑर्डर रिक्वेस्ट नहीं हो सकी।',
        'Order request nahi ho payi.',
        'Could not request order.',
      );
  String get orderWaitingAdminApproval => _t(
        'ऑर्डर अभी भी Lane Cart एडमिन अप्रूवल का इंतज़ार कर रहा है।',
        'Order abhi bhi Lane Cart admin approval ka wait kar raha hai.',
        'Order is still waiting for Lane Cart admin approval.',
      );
  String get couldNotPlaceOrder => _t(
        'ऑर्डर नहीं लगाया जा सका।',
        'Order place nahi ho paya.',
        'Could not place order.',
      );
  String get enquiryTrackTitle =>
      _t('एन्क्वायरी ट्रैक', 'Enquiry track', 'Enquiry track');
  String get statusUpdatesAutomatically => _t(
        'स्टेटस हर कुछ सेकंड में ऑटोमेटिक अपडेट होता है।',
        'Status har kuch second mein automatic update hota hai.',
        'Status updates automatically every few seconds.',
      );
  String get statusTimelineTitle =>
      _t('स्टेटस टाइमलाइन', 'Status timeline', 'Status timeline');
  String orderRequestIdLabel(String id) => _t(
        'ऑर्डर रिक्वेस्ट · $id',
        'Order request · $id',
        'Order request · $id',
      );
  String get orderApprovedTapPlaceOrderHint => _t(
        'अप्रूव्ड! इस प्रोडक्ट को कार्ट में जोड़ने और भुगतान चुनने के लिए नीचे Place order टैप करें।',
        'Approved! Iss product ko cart mein add karne aur payment choose karne ke liye neeche Place order tap karo.',
        'Approved! Tap Place order below to add this product to cart and choose payment.',
      );
  String get orderWaitingAdminApprovalHint => _t(
        'आपकी ऑर्डर रिक्वेस्ट के लिए Lane Cart एडमिन अप्रूवल का इंतज़ार है।',
        'Aapki order request ke liye Lane Cart admin approval ka wait hai.',
        'Waiting for Lane Cart admin to approve your order request.',
      );
  String get sendingRequestEllipsis =>
      _t('रिक्वेस्ट भेजी जा रही है…', 'Sending request…', 'Sending request…');
  String get waitingForAdminApproval => _t(
        'एडमिन अप्रूवल का इंतज़ार',
        'Waiting for admin approval',
        'Waiting for admin approval',
      );
  String get openingPaymentEllipsis => _t(
        'पेमेंट खुल रहा है…',
        'Opening payment…',
        'Opening payment…',
      );
  String get productNotFoundTitle =>
      _t('प्रोडक्ट नहीं मिला', 'Product not found', 'Product not found');
  String orderRequestStatusColon(String status) => _t(
        'ऑर्डर रिक्वेस्ट स्टेटस: $status',
        'Order request status: $status',
        'Order request status: $status',
      );

  // —— Enquiry order screen ——
  String get enquiryNotReadyToOrder => _t(
        'यह एन्क्वायरी अभी ऑर्डर के लिए तैयार नहीं है।',
        'Ye enquiry abhi order ke liye ready nahi hai.',
        'This enquiry is not ready to order yet.',
      );
  String get enterFullNameMin2 => _t(
        'अपना पूरा नाम दर्ज करें (कम से कम 2 अक्षर)',
        'Apna full naam daalo (kam se kam 2 characters)',
        'Enter your full name (at least 2 characters)',
      );
  String get couldNotPlaceEnquiryOrder => _t(
        'एन्क्वायरी ऑर्डर नहीं लगाया जा सका। फिर कोशिश करें।',
        'Enquiry order place nahi ho paya. Phir try karo.',
        'Could not place enquiry order. Try again.',
      );
  String get enquiryOrderTitle =>
      _t('एन्क्वायरी ऑर्डर', 'Enquiry order', 'Enquiry order');
  String get checkoutOnlyForEnquiryMatch => _t(
        'यह चेकआउट केवल आपकी एन्क्वायरी मैच के लिए है — रेगुलर कार्ट के लिए नहीं।',
        'Ye checkout sirf aapki enquiry match ke liye hai — regular cart ke liye nahi.',
        'This checkout is only for your enquiry match — not the regular cart.',
      );
  String alreadyPlacedEnquiryOrder(String id) => _t(
        'आपने पहले ही एक एन्क्वायरी ऑर्डर लगाया है ($id)। फिर से भेजने पर यह बदल जाएगा।',
        'Aapne pehle hi ek enquiry order place kiya hai ($id). Phir submit karne pe ye replace ho jayega.',
        'You already placed an enquiry order ($id). Submitting again will replace it.',
      );
  String get matchedProductTitle =>
      _t('मैच हुआ प्रोडक्ट', 'Matched product', 'Matched product');
  String get deliveryDetailsTitle =>
      _t('डिलीवरी जानकारी', 'Delivery details', 'Delivery details');
  String get yourNameLabel => _t('आपका नाम', 'Your name', 'Your name');
  String get mobileHintDigits69 => _t(
        '10 अंकों का मोबाइल (6–9 से शुरू)',
        '10-digit mobile (starts with 6–9)',
        '10-digit mobile (starts with 6–9)',
      );
  String get deliveryNoteOptionalLabel => _t(
        'डिलीवरी नोट (वैकल्पिक)',
        'Delivery note (optional)',
        'Delivery note (optional)',
      );
  String get deliveryNoteHint => _t(
        'फ्लैट, लैंडमार्क, या समय पसंद',
        'Flat, landmark, or timing preference',
        'Flat, landmark, or timing preference',
      );
  String get addNameAndValidMobile => _t(
        'अपना नाम और मान्य 10 अंकों का मोबाइल जोड़ें।',
        'Apna naam aur valid 10-digit mobile add karo.',
        'Add your name and a valid 10-digit mobile.',
      );
  String get completeDetailsToPlaceEnquiryOrder => _t(
        'यह एन्क्वायरी ऑर्डर लगाने के लिए ऊपर की जानकारी पूरी करें।',
        'Ye enquiry order place karne ke liye upar ki details complete karo.',
        'Complete the details above to place this enquiry order.',
      );
  String get placeEnquiryOrderCta =>
      _t('एन्क्वायरी ऑर्डर लगाएँ', 'Place enquiry order', 'Place enquiry order');
  String paymentOnlineComingSoon(String brand) => _t(
        'एन्क्वायरी ऑर्डर सिर्फ UPI से — COD उपलब्ध नहीं। $brand पेमेंट वेरिफाई करके उसी दिन डिलीवरी कन्फर्म करेगा।',
        'Enquiry order sirf UPI se — COD available nahi. $brand payment verify karke same-day delivery confirm karega.',
        'Enquiry orders are UPI-only — COD is not available. $brand will verify payment and confirm same-day delivery.',
      );

  // —— Enquiry order success ——
  String get enquiryOrderPlacedTitle => _t(
        'एन्क्वायरी ऑर्डर लग गया',
        'Enquiry order placed',
        'Enquiry order placed',
      );
  String brandWillConfirmNextDayDelivery(String brand, String market) => _t(
        '$brand आपके एन्क्वायरी मैच के लिए $market में उसी दिन डिलीवरी कन्फर्म करेगा।',
        '$brand aapke enquiry match ke liye $market mein same-day delivery confirm karega.',
        '$brand will confirm same-day delivery for your enquiry match in $market.',
      );
  String get orderReferenceLabel =>
      _t('ऑर्डर रेफरेंस', 'Order reference', 'Order reference');
  String orderQtyPriceEnquiryLabel(int qty, String price, String enquiryId) =>
      _t(
        '$qty × ₹$price · एन्क्वायरी $enquiryId',
        '$qty × ₹$price · Enquiry $enquiryId',
        '$qty × ₹$price · Enquiry $enquiryId',
      );

  // —— Enquiry success ——
  String get weAreOnItTitle => _t('हम काम पर हैं', 'We’re on it', 'We’re on it');
  String brandWillSearchMarketUpdate(String brand, String market) => _t(
        '$brand $market में खोजेगा और इस एन्क्वायरी को यहाँ अपडेट रखेगा।',
        '$brand $market mein dhundhega aur is enquiry ko yahan update rakhega.',
        '$brand will search $market and keep this enquiry updated here.',
      );
  String get referenceLabel => _t('रेफरेंस', 'Reference', 'Reference');
  String get viewEnquiryDetailsCta => _t(
        'एन्क्वायरी विवरण देखें',
        'View enquiry details',
        'View enquiry details',
      );
  String get backToEnquiriesCta =>
      _t('एन्क्वायरी पर वापस जाएँ', 'Back to enquiries', 'Back to enquiries');

  // —— Enquiry status / tracking (model) ——
  String get enquiryStatusSearchingMarket =>
      _t('बाज़ार में खोज रहे हैं', 'Searching market', 'Searching market');
  String get enquiryStatusFoundInMarket =>
      _t('बाज़ार में मिल गया', 'Found in market', 'Found in market');
  String get enquiryStatusNotAvailable =>
      _t('उपलब्ध नहीं', 'Not available', 'Not available');
  String enquiryTrackingSearching(String market) => _t(
        'आपका प्रोडक्ट अभी भी $market में खोजा जा रहा है। Lane Cart लोकल दुकानों की जाँच कर रहा है — हम आपको यहाँ अपडेट देंगे।',
        'Aapka product abhi bhi $market mein search kiya ja raha hai. Lane Cart local '
            'shops check kar raha hai — hum aapko yahan update karenge.',
        'Your product is still being searched in $market. '
            'Lane Cart is checking local shops — we will update you here.',
      );
  String enquiryTrackingFoundPriced(int price) => _t(
        'प्रोडक्ट मिल गया! कन्फर्म प्राइस ₹$price। आप इस एन्क्वायरी से ऑर्डर के लिए रिक्वेस्ट कर सकते हैं।',
        'Product mil gaya! Confirm price ₹$price. Aap is enquiry se order ke liye '
            'request kar sakte ho.',
        'Product found! Confirmed price ₹$price. '
            'You can request to order from this enquiry.',
      );
  String get enquiryTrackingFoundUnpriced => _t(
        'प्रोडक्ट बाज़ार में मिल गया। Lane Cart से प्राइस कन्फर्मेशन का इंतज़ार है।',
        'Product market mein mil gaya. Lane Cart se price confirmation ka wait hai.',
        'Product found in the market. Waiting for price confirmation from Lane Cart.',
      );
  String get enquiryTrackingNotFound => _t(
        'हमें खेद है — हम अभी बाज़ार में आपका एन्क्वायरी किया गया प्रोडक्ट नहीं ढूँढ पाए।',
        'Humein khed hai — hum abhi market mein aapka enquiry kiya gaya product nahi dhundh paye.',
        'We are sorry — we could not find the product you enquired about in the market right now.',
      );
  String enquiryApologyMessage(String market) => _t(
        'हमें खेद है, हम आपका एन्क्वायरी किया गया प्रोडक्ट नहीं ढूँढ पाए। '
            'Lane Cart ने $market में खोजा लेकिन कोई सही मैच उपलब्ध नहीं था।',
        'Humein khed hai, hum aapka enquiry kiya gaya product nahi dhundh paye. '
            'Lane Cart ne $market mein khoja lekin koi suitable match available nahi tha.',
        'We are sorry, we could not find the product you enquired about. '
            'Lane Cart searched $market but no suitable match was available.',
      );

  // —— Enquiry order status (store) ——
  String get enquiryOrderStatusConfirming => _t(
        'अप्रूव्ड — कन्फर्म हो रहा है',
        'Approved — confirming',
        'Approved — confirming',
      );
  String get enquiryOrderStatusPending => _t(
        'एडमिन अप्रूवल पेंडिंग',
        'Pending admin approval',
        'Pending admin approval',
      );

  // —— Enquiry masthead ——
  String enquiryMastheadSubtitle(String market) => _t(
        'Lane Cart पर नहीं मिला? फोटो भेजें — हम $market में खोजेंगे।',
        'Lane Cart pe nahi mila? Photo bhejo — hum $market mein dhundhenge.',
        'Can’t find it on Lane Cart? Send a photo — we’ll search $market.',
      );

  // —— Auth / Profile (shared) ——
  String get mobileHintShort =>
      _t('10 अंकों का मोबाइल', '10-digit mobile', '10-digit mobile');
  String get yourNameHint => _t('आपका नाम', 'Your name', 'Your name');
  String get emailHintExample =>
      _t('you@example.com', 'you@example.com', 'you@example.com');
  String get accountUpdatedToast =>
      _t('खाता अपडेट हो गया', 'Account update ho gaya', 'Account updated');
  String get requestResetPasswordConfirm => _t(
        'क्या आप Lane Cart से पासवर्ड रीसेट करने के लिए कहना चाहते हैं?',
        'Kya aap Lane Cart se password reset karne ke liye request karna chahte ho?',
        'Request Lane Cart to reset your password?',
      );
  String get resetRequestedConfirmation => _t(
        'रीसेट रिक्वेस्ट भेज दी गई। Lane Cart इस खाते के लिए नया पासवर्ड सेट करेगा।',
        'Reset request bhej di gayi. Lane Cart is account ke liye naya password set karega.',
        'Reset requested. Lane Cart will set a new password for this account.',
      );
  String get passwordUpdatedToast =>
      _t('पासवर्ड अपडेट हो गया', 'Password update ho gaya', 'Password updated');

  // —— Create account screen ——
  String get mobileAlreadyRegisteredEnterPassword => _t(
        'यह मोबाइल पहले से रजिस्टर्ड है। साइन इन करने के लिए पासवर्ड दर्ज करें।',
        'Ye mobile pehle se registered hai. Sign in karne ke liye password daalo.',
        'This mobile is already registered. Enter your password to sign in.',
      );
  String confirmPasswordMustMatch(String fieldLabel) => _t(
        'कन्फर्म पासवर्ड $fieldLabel फ़ील्ड से एग्ज़ैक्टली मैच होना चाहिए',
        'Confirm password $fieldLabel field se exactly match hona chahiye',
        'Confirm password must match the $fieldLabel field exactly',
      );
  String get addressFillHint => _t(
        'स्ट्रीट एड्रेस और 6-अंकों का पिनकोड दर्ज करें, या Remind me later टैप करें',
        'Street address aur 6-digit pincode daalo, ya Remind me later tap karo',
        'Enter street address and 6-digit pincode, or tap Remind me later',
      );
  String get accountCreatedAddAddressLater => _t(
        'खाता बन गया। पता कभी भी Profile या checkout से जोड़ें।',
        'Account ban gaya. Address kabhi bhi Profile ya checkout se add karo.',
        'Account created. Add address anytime from Profile or checkout.',
      );
  String get accountCreatedPleaseSignIn => _t(
        'खाता बन गया। कृपया साइन इन करें।',
        'Account ban gaya. Please sign in karo.',
        'Account created. Please sign in.',
      );
  String get incorrectPasswordTryAgain => _t(
        'पासवर्ड गलत है। फिर कोशिश करें या लॉगिन पर Forgot password इस्तेमाल करें।',
        'Password galat hai. Phir try karo ya login pe Forgot password use karo.',
        'Incorrect password. Try again or use Forgot password on login.',
      );
  String get alreadyHaveAccount => _t(
        'पहले से खाता है',
        'Already have an account',
        'Already have an account',
      );
  String get willCheckMobileAccountHint => _t(
        'हम जाँचेंगे कि इस मोबाइल पर पहले से Lane Cart खाता है या नहीं। ईमेल वैकल्पिक है।',
        'Hum check karenge ki is mobile pe pehle se Lane Cart account hai ya nahi. Email optional hai.',
        'We’ll check if this mobile already has a Lane Cart account. Email is optional.',
      );
  String get fullNameHintExample =>
      _t('जैसे Ayush', 'e.g. Ayush', 'e.g. Ayush');
  String hiNameSetPasswordHint(String name) => _t(
        'नमस्ते $name — पासवर्ड सेट करें, फिर आप डिलीवरी पता जोड़ सकते हैं।',
        'Hi $name — password set karo, phir aap delivery address add kar sakte ho.',
        'Hi $name — set a password, then you can add a delivery address.',
      );
  String get addressOptionalLaterHint => _t(
        'वैकल्पिक — आप इसे बाद में Profile से या ऑर्डर करते समय भी जोड़ सकते हैं।',
        'Optional — aap ise baad mein Profile se ya order karte waqt bhi add kar sakte ho.',
        'Optional — you can also add this later from Profile or when placing an order.',
      );
  String get flatStreetAddressHint =>
      _t('फ्लैट / स्ट्रीट एड्रेस', 'Flat / street address', 'Flat / street address');
  String get localityHint => _t('इलाका', 'Locality', 'Locality');
  String get nearHint => _t('के पास…', 'Near…', 'Near…');
  String get thisMobileIsRegistered => _t(
        'यह मोबाइल रजिस्टर्ड है',
        'This mobile is registered',
        'This mobile is registered',
      );
  String enterPasswordToSignInWith(String mobile) => _t(
        '$mobile से साइन इन करने के लिए अपना पासवर्ड दर्ज करें।',
        '$mobile se sign in karne ke liye apna password daalo.',
        'Enter your password to sign in with $mobile.',
      );

  // —— Wishlist ——
  String wishlistSavedCount(int n) => n == 1
      ? _t('1 सेव', '1 saved', '1 saved')
      : _t('$n सेव', '$n saved', '$n saved');

  // —— Orders screen ——
  String get laneCartOrdersTitle =>
      _t('Lane Cart ऑर्डर', 'Lane Cart orders', 'Lane Cart orders');
  String get productsOrderedFromHomeExplore => _t(
        'होम / एक्सप्लोर से ऑर्डर किए प्रोडक्ट',
        'Home / Explore se order kiye products',
        'Products ordered from Home / Explore',
      );
  String get ordersFromMatchedEnquiries => _t(
        'मैच हुई एन्क्वायरी से लगाए ऑर्डर',
        'Matched enquiries se place kiye orders',
        'Orders placed from matched enquiries',
      );
  String nextDayDeliveryMarket(String market) => _t(
        'उसी दिन डिलीवरी · $market',
        'Same-day delivery · $market',
        'Same-day delivery · $market',
      );
  String moreLinesSuffix(int n) => _t('· +$n और', '· +$n more', '· +$n more');

  // —— Addresses screen ——
  String get addAddressFasterCheckoutHint => _t(
        'Lane Cart पर तेज़ चेकआउट के लिए डिलीवरी पता जोड़ें।',
        'Lane Cart pe fast checkout ke liye delivery address add karo.',
        'Add a delivery address for faster checkout on Lane Cart.',
      );
  String get enterHouseStreetAddress => _t(
        'मकान / स्ट्रीट एड्रेस दर्ज करें',
        'House / street address daalo',
        'Enter house / street address',
      );
  String get enterValidPincode6 => _t(
        'मान्य 6-अंकों का पिनकोड दर्ज करें',
        'Valid 6-digit pincode daalo',
        'Enter a valid 6-digit pincode',
      );
  String get enterCityValidation =>
      _t('शहर दर्ज करें', 'City daalo', 'Enter city');
  String get useAsDefaultDeliveryAddress => _t(
        'डिफ़ॉल्ट डिलीवरी पते के रूप में इस्तेमाल करें',
        'Default delivery address ki tarah use karo',
        'Use as default delivery address',
      );

  // —— Address label fields ——
  String get addressTypeLabel =>
      _t('पते का प्रकार', 'Address type', 'Address type');
  String get shownToAdminDeliveryPartner => _t(
        'Lane Cart एडमिन और डिलीवरी पार्टनर को दिखता है',
        'Lane Cart admin & delivery partner ko dikhta hai',
        'Shown to Lane Cart admin & delivery partner',
      );
  String get saveAddressAsLabel =>
      _t('पता किस नाम से सेव करें', 'Save address as', 'Save address as');
  String get saveAddressAsHint => _t(
        'जैसे Mumma का घर, PG रूम (सिर्फ आप देखते हैं)',
        'Jaise Mumma’s home, PG room (only you see this)',
        'e.g. Mumma’s home, PG room (only you see this)',
      );

  // —— Change password sheet ——
  String get enterCurrentPasswordValidation => _t(
        'अपना वर्तमान पासवर्ड दर्ज करें',
        'Apna current password daalo',
        'Enter your current password',
      );
  String get currentPasswordVerifiedHint => _t(
        'वर्तमान पासवर्ड सत्यापित। नीचे नया पासवर्ड सेट करें।',
        'Current password verify ho gaya. Neeche naya password set karo.',
        'Current password verified. Set a new password below.',
      );
  String get currentPasswordIncorrect => _t(
        'वर्तमान पासवर्ड गलत है',
        'Current password galat hai',
        'Current password is incorrect',
      );
  String get verifyCurrentPasswordFirst => _t(
        'पहले अपना वर्तमान पासवर्ड सत्यापित करें',
        'Pehle apna current password verify karo',
        'Verify your current password first',
      );
  String get newPasswordTooShort => _t(
        'नया पासवर्ड कम से कम 6 अक्षर का हो',
        'Naya password kam se kam 6 characters ka ho',
        'New password must be at least 6 characters',
      );
  String get newConfirmPasswordMismatch => _t(
        'नया पासवर्ड और कन्फर्म पासवर्ड एग्ज़ैक्टली मैच होना चाहिए',
        'Naya password aur confirm password exactly match hona chahiye',
        'New password and confirm password must match exactly',
      );
  String get newPasswordMustDifferFromOld => _t(
        'नया पासवर्ड पुराने पासवर्ड से अलग होना चाहिए',
        'Naya password purane password se alag hona chahiye',
        'New password must be different from the old password',
      );
  String get createNewPasswordConfirmMatch => _t(
        'नया पासवर्ड बनाएँ। कन्फर्म एग्ज़ैक्टली मैच होना चाहिए।',
        'Naya password banao. Confirm exactly match hona chahiye.',
        'Create a new password. Confirm must match exactly.',
      );
  String get enterCurrentPasswordUnlockHint => _t(
        'नए पासवर्ड फ़ील्ड अनलॉक करने के लिए वर्तमान पासवर्ड दर्ज करें।',
        'Naye password fields unlock karne ke liye current password daalo.',
        'Enter your current password to unlock new password fields.',
      );
  String get oldPasswordHint =>
      _t('पुराना पासवर्ड', 'Old password', 'Old password');
  String get verifyPasswordCta =>
      _t('पासवर्ड सत्यापित करें', 'Verify password', 'Verify password');

  // —— Keys used by home/explore/product wiring ——
  String productOutOfStock(String name) => _t(
        '$name स्टॉक में नहीं है',
        '$name stock mein nahi hai',
        '$name is out of stock',
      );
  String get priceBidMaxMessage => _t(
        'आपने इस प्रोडक्ट के लिए सभी बिड मौके इस्तेमाल कर लिए (24 घंटे)। लिस्टेड कीमत पर खरीदें या बाद में कोशिश करें।',
        'Is product ke liye saari bid chances use ho gayi (24h). Listed price pe kharido ya baad mein try karo.',
        'You’ve used all bid chances for this product (24h). Buy at listed price or try again later.',
      );
  String priceOfferSentAddedToCart(
    String price,
    int attempt,
    int maxAttempts,
  ) =>
      _t(
        'ऑफर ₹$price भेजा ($attempt/$maxAttempts)। प्रोडक्ट कार्ट में है — एडमिन अप्रूवल के बाद ऑर्डर करें।',
        'Offer ₹$price bheja ($attempt/$maxAttempts). Product cart mein hai — admin approval ke baad order karo.',
        'Offer ₹$price sent ($attempt/$maxAttempts). Product added to cart — place order after admin approval.',
      );
  String stockLeftCount(int n) => n == 1
      ? _t('1 बची', '1 left', '1 in stock')
      : _t('$n बची', '$n left', '$n in stock');
  String piecesToBrowse(int n) => n == 1
      ? _t('1 पीस देखें', '1 piece browse karo', '1 piece to browse')
      : _t('$n पीस देखें', '$n pieces browse karo', '$n pieces to browse');
  String picksNearYou(int n) => n == 1
      ? _t('आपके पास 1 पिक', 'Aapke paas 1 pick', '1 pick near you')
      : _t('आपके पास $n पिक्स', 'Aapke paas $n picks', '$n picks near you');
  String get offerMoodVeryLow => _t(
        'सबसे कम कीमत — रिक्वेस्ट लगेगी',
        'Sabse kam price — request lagegi',
        'Lowest price — request needed',
      );
  String get offerMoodLow => _t(
        'न्यूनतम से ऊपर — डायरेक्ट ऑर्डर',
        'Minimum se upar — direct order',
        'Above minimum — direct order',
      );
  String get offerMoodModerate => _t(
        'अच्छी कीमत — बिना रिक्वेस्ट ऑर्डर',
        'Achhi price — bina request order',
        'Good price — order without request',
      );
  String get offerMoodCloseToListed => _t(
        'लिस्टेड के करीब — डायरेक्ट चेकआउट',
        'Listed ke paas — direct checkout',
        'Close to listed — direct checkout',
      );
  String get offerMoodAboveAvgLow => _t(
        'औसत से ऊपर — डायरेक्ट ऑर्डर, बिना रिक्वेस्ट',
        'Avg se upar — direct order, bina request',
        'Above avg — direct order, no request',
      );
  String get offerMoodAboveAvgMid => _t(
        'अच्छा बंप — तुरंत चेकआउट',
        'Achha bump — turant checkout',
        'Nice bump — checkout instantly',
      );
  String get offerMoodAboveAvgHigh => _t(
        'मज़बूत ऑफर — सीधे कार्ट',
        'Strong offer — seedha cart',
        'Strong offer — direct to cart',
      );
  String get offerMoodTopOffer => _t(
        'टॉप ऑफर — बिना अप्रूवल ऑर्डर',
        'Top offer — bina approval order',
        'Top offer — order without approval',
      );

  // —— Cart / payment (added) ——
  String get increasingPriceMayHelp => _t(
        'ज़्यादा कीमत देने से मदद मिल सकती है',
        'Price increase karne se help ho sakti hai',
        'Increasing price may help you',
      );
  String get upiIdHintExample =>
      _t('yourname@oksbi', 'yourname@oksbi', 'yourname@oksbi');

  // —— Enquiry details (product found panel) ——
  String get productFoundLabel =>
      _t('प्रोडक्ट मिल गया', 'Product mil gaya', 'Product found');

  // —— Enquiry mock data (status / blocked reasons) ——
  String get enquiryBlockedSearching => _t(
        'आपका प्रोडक्ट अभी भी बाज़ार में खोजा जा रहा है।',
        'Aapka product abhi bhi market mein search kiya ja raha hai.',
        'Your product is still being searched in the market.',
      );
  String get enquiryBlockedNotFound => _t(
        'यह एन्क्वायरी मैच नहीं हो सकी। ऑर्डर के लिए रिक्वेस्ट उपलब्ध नहीं है।',
        'Ye enquiry match nahi ho payi. Request to order available nahi hai.',
        'This enquiry could not be matched. Request to order is not available.',
      );
  String get enquiryBlockedPriceNotConfirmed => _t(
        'इस एन्क्वायरी के लिए अभी प्राइस कन्फर्म नहीं हुआ है।',
        'Is enquiry ke liye abhi price confirm nahi hua hai.',
        'Price is not confirmed yet for this enquiry.',
      );
  String get enquiryHintCheckingMarket => _t(
        'Lane Cart मैच के लिए बाज़ार में जाँच कर रहा है।',
        'Lane Cart match ke liye market mein check kar raha hai.',
        'Lane Cart is checking the market for a match.',
      );
  String get enquiryHintMatchFound => _t(
        'बाज़ार में मिलता-जुलता प्रोडक्ट मिल गया।',
        'Market mein matching product mil gaya.',
        'A matching product was found in the market.',
      );
  String get enquiryHintNoMatch => _t(
        'इस एन्क्वायरी के लिए कोई सटीक मैच नहीं मिला।',
        'Is enquiry ke liye koi exact match nahi mila.',
        'No exact match was found for this enquiry.',
      );

  // —— Enquiry / order service error fallbacks ——
  String get laneCartServerNotReachableWifiHint => _t(
        'Lane Cart सर्वर तक नहीं पहुँच पा रहे। Customers Backend पोर्ट 2100 पर शुरू करें और फोन को उसी Wi‑Fi पर रखें।',
        'Lane Cart server tak nahi pahunch paye. Customers Backend port 2100 pe start karo aur phone ko same Wi‑Fi pe rakho.',
        'Lane Cart server not reachable. Start Customers Backend on port 2100 and keep phone on the same Wi‑Fi.',
      );
  String get connectionFailedCheckWifiBackend => _t(
        'कनेक्शन फेल हो गया। Wi‑Fi जाँचें और देखें कि Customers Backend चल रहा है।',
        'Connection fail ho gaya. Wi‑Fi check karo aur dekho Customers Backend chal raha hai.',
        'Connection failed. Check Wi‑Fi and that Customers Backend is running.',
      );
  String get requestFailedFallback =>
      _t('रिक्वेस्ट फेल हो गई', 'Request fail ho gayi', 'Request failed');
  String get failedToLoadEnquiries => _t(
        'एन्क्वायरी लोड नहीं हो सकीं',
        'Enquiries load nahi ho payi',
        'Failed to load enquiries',
      );
  String get failedToLoadEnquiry => _t(
        'एन्क्वायरी लोड नहीं हो सकी',
        'Enquiry load nahi ho payi',
        'Failed to load enquiry',
      );
  String get photoFileNotFound => _t(
        'फोटो फाइल नहीं मिली',
        'Photo file nahi mili',
        'Photo file not found',
      );
  String get failedToUploadPhoto => _t(
        'फोटो अपलोड नहीं हो सकी',
        'Photo upload nahi ho payi',
        'Failed to upload photo',
      );
  String failedToUploadPhotoCode(int code) => _t(
        'फोटो अपलोड नहीं हो सकी ($code)',
        'Photo upload nahi ho payi ($code)',
        'Failed to upload photo ($code)',
      );
  String get uploadSucceededPhotoUrlMissing => _t(
        'अपलोड सफल रहा पर photoUrl नहीं मिला',
        'Upload successful raha par photoUrl nahi mila',
        'Upload succeeded but photoUrl was missing',
      );
  String get saveValidMobileBeforeEnquiry => _t(
        'एन्क्वायरी भेजने से पहले Sign in में मान्य 10 अंकों का मोबाइल सेव करें।',
        'Enquiry submit se pehle Sign in mein valid 10-digit mobile save karo.',
        'Save a valid 10-digit mobile under Sign in before submitting an enquiry.',
      );
  String get failedToSubmitEnquiry => _t(
        'एन्क्वायरी भेजी नहीं जा सकी',
        'Enquiry submit nahi ho payi',
        'Failed to submit enquiry',
      );
  String failedToSubmitEnquiryCode(int code) => _t(
        'एन्क्वायरी भेजी नहीं जा सकी ($code)',
        'Enquiry submit nahi ho payi ($code)',
        'Failed to submit enquiry ($code)',
      );
  String get enquirySavedResponseIncomplete => _t(
        'एन्क्वायरी सेव हो गई पर सर्वर का जवाब अधूरा था',
        'Enquiry save ho gayi par server ka jawab incomplete tha',
        'Enquiry saved but server response was incomplete',
      );
  String get genericUpdateLabel => _t('अपडेट', 'Update', 'Update');
  String get failedToLoadEnquiryOrders => _t(
        'एन्क्वायरी ऑर्डर लोड नहीं हो सके',
        'Enquiry orders load nahi ho paye',
        'Failed to load enquiry orders',
      );
  String get addNameValidMobileToPlaceOrder => _t(
        'ऑर्डर करने के लिए अपना नाम और मान्य 10 अंकों का मोबाइल जोड़ें।',
        'Order place karne ke liye apna naam aur valid 10-digit mobile add karo.',
        'Add your name and a valid 10-digit mobile to place this order.',
      );
  String get failedToPlaceEnquiryOrder => _t(
        'एन्क्वायरी ऑर्डर नहीं लगाया जा सका',
        'Enquiry order place nahi ho paya',
        'Failed to place enquiry order',
      );
  String get reenterNewPassword => _t(
        'नया पासवर्ड फिर से दर्ज करें',
        'Naya password dobara daalo',
        'Re-enter new password exactly',
      );

  // —— Change password sheet ——
  String get newPasswordMinLength6 => _t(
        'नया पासवर्ड कम से कम 6 अक्षर का होना चाहिए',
        'Naya password kam se kam 6 characters ka hona chahiye',
        'New password must be at least 6 characters',
      );
  String get newConfirmPasswordMustMatchExactly => _t(
        'नया पासवर्ड और कन्फर्म पासवर्ड एग्ज़ैक्टली मैच होने चाहिए',
        'Naya password aur confirm password exactly match hone chahiye',
        'New password and confirm password must match exactly',
      );
  String get newPasswordDifferentFromOld => _t(
        'नया पासवर्ड पुराने पासवर्ड से अलग होना चाहिए',
        'Naya password purane password se alag hona chahiye',
        'New password must be different from the old password',
      );
  String get createNewPasswordConfirmHint => _t(
        'नया पासवर्ड बनाएँ। कन्फर्म एग्ज़ैक्टली मैच होना चाहिए।',
        'Naya password banao. Confirm exactly match hona chahiye.',
        'Create a new password. Confirm must match exactly.',
      );
  String get signInAgainToChangePassword => _t(
        'पासवर्ड बदलने के लिए फिर से साइन इन करें',
        'Password change karne ke liye phir se sign in karo',
        'Sign in again to change password',
      );
  String get failedToLoadProfile => _t(
        'प्रोफ़ाइल लोड नहीं हो सकी',
        'Profile load nahi ho payi',
        'Failed to load profile',
      );

  // —— Validation / support leftovers ——
  String get enterYourMobileNumber => _t(
        'अपना मोबाइल नंबर दर्ज करें',
        'Apna mobile number daalo',
        'Enter your mobile number',
      );
  String get enterValid10DigitMobile => _t(
        'मान्य 10 अंकों का मोबाइल नंबर दर्ज करें',
        'Valid 10-digit mobile number daalo',
        'Enter a valid 10-digit mobile number',
      );
  String get mobileShouldStart6789 => _t(
        'मोबाइल नंबर 6, 7, 8 या 9 से शुरू होना चाहिए',
        'Mobile number 6, 7, 8 ya 9 se start hona chahiye',
        'Mobile number should start with 6, 7, 8, or 9',
      );
  String get enterYourUpiId =>
      _t('अपनी UPI ID दर्ज करें', 'Apni UPI ID daalo', 'Enter your UPI ID');
  String get upiIdShouldLookLike => _t(
        'UPI ID ऐसे हो: name@bank',
        'UPI ID aise ho: name@bank',
        'UPI ID should look like name@bank',
      );
  String get enterValidUpiIdExample => _t(
        'मान्य UPI ID दर्ज करें (जैसे name@oksbi)',
        'Valid UPI ID daalo (jaise name@oksbi)',
        'Enter a valid UPI ID (e.g. name@oksbi)',
      );
  String get enterValidEmailAddress => _t(
        'मान्य ईमेल पता दर्ज करें',
        'Valid email address daalo',
        'Enter a valid email address',
      );
  String get couldNotOpenPhoneDialer => _t(
        'फोन डायलर नहीं खुल सका',
        'Phone dialer nahi khul saka',
        'Could not open phone dialer',
      );
  String get supportWhatsAppPrefill => _t(
        'नमस्ते Lane Cart सपोर्ट, मुझे अपने ऑर्डर में मदद चाहिए।',
        'Hi Lane Cart support, mujhe apne order mein help chahiye.',
        'Hi Lane Cart support, I need help with my order.',
      );
  String whatsappNotAvailableCall(String phone) => _t(
        'WhatsApp उपलब्ध नहीं। इसके बजाय $phone पर कॉल करें।',
        'WhatsApp available nahi. Iske bajaye $phone par call karo.',
        'WhatsApp not available. Call $phone instead.',
      );
  String get callSupport =>
      _t('सपोर्ट को कॉल करें', 'Support ko call karo', 'Call support');
  String get chooseNumberToDial => _t(
        'डायल करने के लिए नंबर चुनें',
        'Dial karne ke liye number choose karo',
        'Choose a number to dial',
      );
  String get whatsappSupport =>
      _t('WhatsApp सपोर्ट', 'WhatsApp support', 'WhatsApp support');
  String get chooseNumberToChat => _t(
        'चैट के लिए नंबर चुनें',
        'Chat ke liye number choose karo',
        'Choose a number to chat',
      );

  // —— Browse category labels (keys stay English) ——
  String get categoryAll => _t('सभी', 'All', 'All');
  String get categoryChikanAndEmbroidery =>
      _t('चिकन और कढ़ाई', 'Chikan and Embroidery', 'Chikan and Embroidery');
  String get categoryWomensFashion =>
      _t('महिला फैशन', "Women's Fashion", "Women's Fashion");
  String get categoryToysAndGifts =>
      _t('खिलौने और गिफ्ट्स', 'Toys and Gifts', 'Toys and Gifts');
  String get categoryDecorativeItems =>
      _t('सजावटी सामान', 'Decorative Items', 'Decorative Items');
  String get categoryArtificialJewelry =>
      _t('आर्टिफिशियल ज्वेलरी', 'Artificial Jewelry', 'Artificial Jewelry');

  String browseCategoryLabel(String name) {
    switch (name.trim()) {
      case 'All':
        return categoryAll;
      case 'Chikan and Embroidery':
        return categoryChikanAndEmbroidery;
      case "Women's Fashion":
        return categoryWomensFashion;
      case 'Toys and Gifts':
        return categoryToysAndGifts;
      case 'Decorative Items':
        return categoryDecorativeItems;
      case 'Artificial Jewelry':
        return categoryArtificialJewelry;
      default:
        return name;
    }
  }

  String get badgeBestseller =>
      _t('बेस्टसेलर', 'Bestseller', 'Bestseller');
  String get badgeTrending => _t('ट्रेंडिंग', 'Trending', 'Trending');
  String get badgeNew => _t('नया', 'New', 'New');
  String get badgePremium => _t('प्रीमियम', 'Premium', 'Premium');

  // —— Login / auth footer ——
  String get laneCartCustomers =>
      _t('Lane Cart', 'Lane Cart', 'Lane Cart');
  String get empoweringCustomers => _t(
        'अपने शहर के बाज़ार से खरीदो — उसी दिन घर तक डिलीवरी।',
        'Apne sheher ke bazaar se kharido — same day ghar tak delivery.',
        'Shop from your city’s market — delivered to your door the same day.',
      );
  String get guidance => _t('GUIDANCE', 'GUIDANCE', 'GUIDANCE');
  String get guidanceBodyCustomers => _t(
        'नीचे दिए लिंक से Lane Cart जानें, नियम देखें, या सपोर्ट टीम से बात करें।',
        'Neeche diye links se Lane Cart jaano, rules dekho, ya support team se baat karo.',
        'Use the product links below to learn about Lane Cart, view terms, or reach our support team.',
      );
  String get product => _t('PRODUCT', 'PRODUCT', 'PRODUCT');
  String get whyLaneCart =>
      _t('Why Lane Cart', 'Why Lane Cart', 'Why Lane Cart');
  String get help => _t('Help', 'Help', 'Help');
  String get support => _t('Support', 'Support', 'Support');
  String get footerCopyrightCustomers => _t(
        '© 2026 Lane Cart. All rights reserved.',
        '© 2026 Lane Cart. Sab rights reserved.',
        '© 2026 Lane Cart. All rights reserved.',
      );
  String get whyLaneCartCustomersIntro => _t(
        'Lane Cart आपको Aminabad जैसी लोकल मार्केट को आसानी से घर बैठे शॉप करने देता है।',
        'Lane Cart aapko Aminabad jaisi local market ko aasani se ghar baithe shop karne deta hai.',
        'Lane Cart makes shopping your local market — like Aminabad — easy from home.',
      );
  String get whyBenefitLocalShops =>
      _t('लोकल दुकानें', 'Local shops', 'Local shops');
  String get whyBenefitLocalShopsBody => _t(
        'असली बाज़ार की दुकानों से खरीदें — सिर्फ कैटलॉग नहीं।',
        'Asli bazaar ki dukaanon se kharido — sirf catalog nahi.',
        'Buy from real market shops — not just a generic catalog.',
      );
  String get whyBenefitNextDay =>
      _t('उसी दिन डिलीवरी', 'Same-day delivery', 'Same-day delivery');
  String get whyBenefitNextDayBody => _t(
        'आज ऑर्डर करें, उसी दिन Lucknow coverage में डिलीवरी।',
        'Aaj order karo, same day Lucknow coverage mein delivery.',
        'Order today, get delivery the same day in Lucknow coverage.',
      );
  String get whyBenefitRealPhotos =>
      _t('असली प्रोडक्ट फोटो', 'Asli product photos', 'Real product photos');
  String get whyBenefitRealPhotosBody => _t(
        'साफ फोटो से सही चीज़ चुनना आसान।',
        'Saaf photos se sahi cheez choose karna aasaan.',
        'Clear photos help you pick the right piece with confidence.',
      );
  String get whyBenefitFairPrice =>
      _t('कीमत ऑफर', 'Price offer', 'Price offers');
  String get whyBenefitFairPriceBody => _t(
        'स्लाइडर से अपनी कीमत चुनें — कई बार डायरेक्ट ऑर्डर भी।',
        'Slider se apni price choose karo — kai baar direct order bhi.',
        'Set your price on the slider — often checkout directly.',
      );
  String get whyBenefitSupport =>
      _t('मदद हमेशा', 'Help hamesha', 'Help when you need it');
  String get whyBenefitSupportBody => _t(
        'ऑर्डर, enquiry या return के लिए सपोर्ट एक टैप दूर।',
        'Order, enquiry ya return ke liye support ek tap door.',
        'Support for orders, enquiries, and returns is one tap away.',
      );

  String productBadgeLabel(String badge) {
    switch (badge.trim().toLowerCase()) {
      case 'approved offer':
        return badgeApprovedOffer;
      case 'bid pending':
        return badgeBidPending;
      case 'bestseller':
        return badgeBestseller;
      case 'trending':
        return badgeTrending;
      case 'new':
        return badgeNew;
      case 'premium':
        return badgePremium;
      default:
        return badge;
    }
  }
}
