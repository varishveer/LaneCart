import 'app_language.dart';

part 'app_strings_catalog.dart';

/// Central UI copy for English, Hinglish, and Hindi.
class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  String _t(String en, String hinglish, String hi) => switch (language) {
        AppLanguage.english => en,
        AppLanguage.hinglish => hinglish,
        AppLanguage.hindi => hi,
      };

  // —— Language picker ——
  String get chooseLanguage =>
      _t('Choose your language', 'Apni language choose karo', 'अपनी भाषा चुनें');
  String get chooseLanguageSubtitle => _t(
        'You can change this anytime from Profile',
        'Ye baad mein Profile se change kar sakte ho',
        'आप इसे कभी भी प्रोफ़ाइल से बदल सकते हैं',
      );
  String get continueLabel => _t('Continue', 'Continue', 'जारी रखें');
  String get languageMenu => _t('Language', 'Language', 'भाषा');
  String get appLanguage =>
      _t('App language', 'App language', 'ऐप की भाषा');
  String get changeLanguage =>
      _t('Change language', 'Language badlo', 'भाषा बदलें');

  // —— Common ——
  String get cancel => _t('Cancel', 'Cancel', 'रद्द करें');
  String get save => _t('Save', 'Save', 'सेव करें');
  String get retry => _t('Retry', 'Retry', 'फिर से कोशिश करें');
  String get ok => _t('OK', 'OK', 'ठीक है');
  String get loading => _t('Loading...', 'Loading...', 'लोड हो रहा है...');
  String get somethingWrong => _t(
        'Something went wrong. Please try again.',
        'Kuch galat ho gaya. Phir try karo.',
        'कुछ गलत हो गया। कृपया फिर कोशिश करें।',
      );

  // —— Nav ——
  String get navHome => _t('Home', 'Home', 'होम');
  String get navInventory => _t('Inventory', 'Inventory', 'इन्वेंटरी');
  String get navOrders => _t('Orders', 'Orders', 'ऑर्डर');
  String get navProfile => _t('Profile', 'Profile', 'प्रोफ़ाइल');

  // —— Landing ——
  String get growBusiness => _t(
        'Grow Your Business with Lane Cart',
        'Lane Cart ke saath apna business badhao',
        'लेन कार्ट के साथ अपना व्यवसाय बढ़ाएँ',
      );
  String get growBusinessBody => _t(
        'Lane Cart is a platform for vendors in Lucknow to sell products online and reach more customers at their doorstep.',
        'Lane Cart Lucknow ke vendors ke liye platform hai — online becho aur zyada customers tak pahucho.',
        'लेन कार्ट लखनऊ के विक्रेताओं के लिए प्लेटफ़ॉर्म है — ऑनलाइन बेचें और अधिक ग्राहकों तक पहुँचें।',
      );
  String get getStartedNow =>
      _t('Get started Now', 'Ab shuru karo', 'अभी शुरू करें');
  String get login => _t('Login', 'Login', 'लॉगिन');
  String get registerShop =>
      _t('Register shop', 'Shop register karo', 'दुकान रजिस्टर करें');

  // —— Auth / Login ——
  String get welcomeBack =>
      _t('Welcome back', 'Welcome back', 'वापसी पर स्वागत है');
  String get loginToShop => _t(
        'Login to your shop account',
        'Apne shop account mein login karo',
        'अपने दुकान खाते में लॉगिन करें',
      );
  String get phoneNumber =>
      _t('Phone Number', 'Phone Number', 'फ़ोन नंबर');
  String get password => _t('Password', 'Password', 'पासवर्ड');
  String get rememberMe => _t('Remember me', 'Mujhe yaad rakho', 'मुझे याद रखें');
  String get forgotPassword =>
      _t('Forgot password?', 'Password bhool gaye?', 'पासवर्ड भूल गए?');
  String get enterPhonePassword => _t(
        'Enter phone number and password',
        'Phone number aur password daalo',
        'फ़ोन नंबर और पासवर्ड डालें',
      );
  String get alreadyHaveShop => _t(
        'Already have a shop?',
        'Pehle se shop hai?',
        'पहले से दुकान है?',
      );
  String get loginHere => _t('Login here', 'Yahan login karo', 'यहाँ लॉगिन करें');
  String get shopRegistration =>
      _t('Shop Registration', 'Shop Registration', 'दुकान पंजीकरण');
  String get submitApplication =>
      _t('Submit Application', 'Application bhejo', 'आवेदन जमा करें');
  String get businessDetails =>
      _t('Business Details', 'Business Details', 'व्यवसाय विवरण');
  String get contactInfo =>
      _t('Contact Info', 'Contact Info', 'संपर्क जानकारी');
  String get verification =>
      _t('Verification', 'Verification', 'सत्यापन');
  String get shopName => _t('Shop Name', 'Shop Name', 'दुकान का नाम');
  String get businessCategory =>
      _t('Business Category', 'Business Category', 'व्यवसाय श्रेणी');
  String get marketLocation =>
      _t('Market Location', 'Market Location', 'बाज़ार स्थान');
  String get ownerName => _t('Owner Name', 'Owner Name', 'मालिक का नाम');
  String get mobileNumber =>
      _t('Mobile Number', 'Mobile Number', 'मोबाइल नंबर');
  String get shopPhoto => _t('Shop Photo', 'Shop Photo', 'दुकान की फ़ोटो');
  String get paymentQr => _t('Payment QR', 'Payment QR', 'पेमेंट QR');
  String get uploadPhoto =>
      _t('Upload Photo', 'Photo upload karo', 'फ़ोटो अपलोड करें');
  String get changePhoto =>
      _t('Change Photo', 'Photo badlo', 'फ़ोटो बदलें');
  String get pendingApproval =>
      _t('Pending Approval', 'Approval pending hai', 'अनुमोदन लंबित');
  String get pendingApprovalBody => _t(
        'Your registration is under review. Full access unlocks after admin approval.',
        'Aapki registration review mein hai. Admin approve karega tab full access milega.',
        'आपका पंजीकरण समीक्षा में है। एडमिन मंज़ूरी के बाद पूरा एक्सेस मिलेगा।',
      );

  // —— Profile ——
  String get profile => _t('Profile', 'Profile', 'प्रोफ़ाइल');
  String get monthlySales =>
      _t('Monthly Sales', 'Is mahine ki sales', 'मासिक बिक्री');
  String get thisMonth => _t('This month', 'Is mahine', 'इस महीने');
  String get totalOrders =>
      _t('Total Orders', 'Total orders', 'कुल ऑर्डर');
  String get allTime => _t('All time', 'Sab time', 'सभी समय');
  String get shopManagement =>
      _t('SHOP MANAGEMENT', 'SHOP MANAGEMENT', 'दुकान प्रबंधन');
  String get support => _t('SUPPORT', 'SUPPORT', 'सहायता');
  String get priceRequests =>
      _t('Price requests', 'Price requests', 'कीमत अनुरोध');
  String get returnsAndExchanges => _t(
        'Returns & exchanges',
        'Returns & exchanges',
        'रिटर्न और एक्सचेंज',
      );
  String get editShopDetails =>
      _t('Edit Shop Details', 'Shop details edit karo', 'दुकान विवरण संपादित करें');
  String get subscriptionSettings => _t(
        'Subscription Settings',
        'Subscription settings',
        'सदस्यता सेटिंग्स',
      );
  String get changePassword =>
      _t('Change Password', 'Password badlo', 'पासवर्ड बदलें');
  String get helpSupport =>
      _t('Help & Support', 'Help & Support', 'सहायता और समर्थन');
  String get logout => _t('Logout', 'Logout', 'लॉग आउट');
  String get logoutConfirm => _t(
        'Are you sure you want to logout from your shop account?',
        'Kya aap shop account se logout karna chahte ho?',
        'क्या आप अपने दुकान खाते से लॉग आउट करना चाहते हैं?',
      );
  String get yourShop => _t('Your Shop', 'Aapki shop', 'आपकी दुकान');
  String get failedLoadProfile => _t(
        'Failed to load profile',
        'Profile load nahi hua',
        'प्रोफ़ाइल लोड नहीं हो सकी',
      );
  String get profilePhotoUpdated => _t(
        'Profile photo updated',
        'Profile photo update ho gayi',
        'प्रोफ़ाइल फ़ोटो अपडेट हो गई',
      );
  String get profilePhotoRemoved => _t(
        'Profile photo removed',
        'Profile photo hata di',
        'प्रोफ़ाइल फ़ोटो हटा दी गई',
      );

  // —— Home / Inventory / Orders chrome ——
  String get addProduct =>
      _t('Add Product', 'Product add karo', 'उत्पाद जोड़ें');
  String get editProduct =>
      _t('Edit Product', 'Product edit karo', 'उत्पाद संपादित करें');
  String get pricingStock =>
      _t('Pricing & Stock', 'Price & Stock', 'कीमत और स्टॉक');
  String get minimumPrice =>
      _t('Minimum Price (₹) *', 'Minimum Price (₹) *', 'न्यूनतम कीमत (₹) *');
  String get averagePrice =>
      _t('Average Price (₹) *', 'Average Price (₹) *', 'औसत कीमत (₹) *');
  String get maxPrice =>
      _t('Max Price (₹) *', 'Max Price (₹) *', 'अधिकतम कीमत (₹) *');
  String get priceHintMin => _t(
        'Slider start for customers',
        'Customer slider ka starting price',
        'ग्राहक स्लाइडर की शुरुआती कीमत',
      );
  String get priceHintAvg => _t(
        'Listed / cart price',
        'Listed / cart price',
        'लिस्टेड / कार्ट कीमत',
      );
  String get priceHintMax => _t(
        'Slider maximum for customers',
        'Customer slider ka maximum',
        'ग्राहक स्लाइडर की अधिकतम कीमत',
      );
  String get priceRangeHelp => _t(
        'Customers will bargain between Minimum and Max. Average is the listed price (quarter point on the slider).',
        'Customers Minimum aur Max ke beech bargain karenge. Average listed price hai (slider ka quarter point).',
        'ग्राहक न्यूनतम और अधिकतम के बीच सौदा करेंगे। औसत लिस्टेड कीमत है (स्लाइडर का चौथाई बिंदु)।',
      );
  String get stockQuantity =>
      _t('Stock Quantity', 'Stock Quantity', 'स्टॉक मात्रा');
  String get markInStock =>
      _t('Mark as In Stock', 'In stock mark karo', 'स्टॉक में चिह्नित करें');
  String get productVisibleCustomers => _t(
        'Product will be visible to customers',
        'Product customers ko dikhega',
        'उत्पाद ग्राहकों को दिखेगा',
      );
  String get productName =>
      _t('Product name', 'Product ka naam', 'उत्पाद का नाम');
  String get category => _t('Category', 'Category', 'श्रेणी');
  String get description =>
      _t('Description', 'Description', 'विवरण');
  String get enterProductName => _t(
        'Please enter product name',
        'Product name daalo',
        'कृपया उत्पाद नाम डालें',
      );
  String get selectCategory => _t(
        'Please select a category',
        'Category select karo',
        'कृपया श्रेणी चुनें',
      );
  String get enterAllPrices => _t(
        'Please enter minimum, average and max price',
        'Minimum, average aur max price daalo',
        'कृपया न्यूनतम, औसत और अधिकतम कीमत डालें',
      );
  String get invalidMinPrice => _t(
        'Please enter a valid minimum price',
        'Sahi minimum price daalo',
        'कृपया सही न्यूनतम कीमत डालें',
      );
  String get invalidAvgPrice => _t(
        'Please enter a valid average price',
        'Sahi average price daalo',
        'कृपया सही औसत कीमत डालें',
      );
  String get invalidMaxPrice => _t(
        'Please enter a valid max price',
        'Sahi max price daalo',
        'कृपया सही अधिकतम कीमत डालें',
      );
  String get minGreaterAvg => _t(
        'Minimum price cannot be greater than average price',
        'Minimum average se zyada nahi ho sakta',
        'न्यूनतम कीमत औसत से अधिक नहीं हो सकती',
      );
  String get maxLessAvg => _t(
        'Max price cannot be less than average price',
        'Max average se kam nahi ho sakta',
        'अधिकतम कीमत औसत से कम नहीं हो सकती',
      );

  // —— Orders ——
  String get orders => _t('Orders', 'Orders', 'ऑर्डर');
  String get newOrders => _t('New', 'New', 'नए');
  String get preparing => _t('Preparing', 'Preparing', 'तैयार हो रहे');
  String get ready => _t('Ready', 'Ready', 'तैयार');
  String get delivered => _t('Delivered', 'Delivered', 'डिलीवर');
  String get issues => _t('Issues', 'Issues', 'समस्याएँ');
  String get noOrders => _t(
        'No orders here yet',
        'Yahan abhi koi order nahi',
        'यहाँ अभी कोई ऑर्डर नहीं',
      );
  String get todayEarnings =>
      _t('Today\'s Earnings', 'Aaj ki kamai', 'आज की कमाई');
  String get orderDetails =>
      _t('Order Details', 'Order details', 'ऑर्डर विवरण');

  // —— Inventory ——
  String get inventory => _t('Inventory', 'Inventory', 'इन्वेंटरी');
  String get searchProducts =>
      _t('Search products', 'Products dhundo', 'उत्पाद खोजें');
  String get inStock => _t('In stock', 'In stock', 'स्टॉक में');
  String get outOfStock =>
      _t('Out of stock', 'Out of stock', 'स्टॉक खत्म');
  String get deleteProduct =>
      _t('Delete product', 'Product delete karo', 'उत्पाद हटाएँ');

  // —— Subscription / billing short ——
  String get subscriptionExpired => _t(
        'Subscription expired',
        'Subscription expire ho gayi',
        'सदस्यता समाप्त',
      );
  String get renewSubscription =>
      _t('Renew subscription', 'Subscription renew karo', 'सदस्यता नवीनीकरण');

  // —— Register extras ——
  String get joinMarketplace => _t(
        'Join Lane Cart Marketplace',
        'Lane Cart Marketplace join karo',
        'लेन कार्ट मार्केटप्लेस से जुड़ें',
      );
  String get joinMarketplaceBody => _t(
        'Digitize your Lucknow legacy and reach thousands of customers across the city.',
        'Apne Lucknow business ko digital banao aur sheher bhar customers tak pahucho.',
        'अपने लखनऊ विरासत को डिजिटल बनाएँ और शहर भर के ग्राहकों तक पहुँचें।',
      );
  String get applicationSubmitted => _t(
        'Application Submitted!',
        'Application submit ho gayi!',
        'आवेदन जमा हो गया!',
      );
  String get saveLoginDetails => _t(
        'Save your login details',
        'Apne login details save kar lo',
        'अपने लॉगिन विवरण सेव कर लें',
      );
  String get pleaseUploadShopPhoto => _t(
        'Please upload shop photo',
        'Shop photo upload karo',
        'कृपया दुकान की फ़ोटो अपलोड करें',
      );
  String get pleaseUploadPaymentQr => _t(
        'Please upload payment QR',
        'Payment QR upload karo',
        'कृपया पेमेंट QR अपलोड करें',
      );
  String get pleaseEnterPaymentUtrId => _t(
        'Please enter your UPI ID (e.g. shopname@oksbi)',
        'Apni UPI ID daalo (jaise shopname@oksbi)',
        'कृपया अपनी UPI ID डालें (जैसे shopname@oksbi)',
      );
  String get pleaseEnterValidPaymentUtrId => _t(
        'Enter a valid UPI ID (name@bank) or UTR (8–40 letters/numbers)',
        'Valid UPI ID (name@bank) ya UTR (8–40 letters/numbers) daalo',
        'मान्य UPI ID (name@bank) या UTR (8–40 अक्षर/अंक) डालें',
      );
  String get paymentUtrIdLabel =>
      _t('Shop UPI ID', 'Shop UPI ID', 'दुकान UPI ID');
  String get paymentUtrIdHint => _t(
        'e.g. shopname@oksbi',
        'jaise shopname@oksbi',
        'जैसे shopname@oksbi',
      );
  String get paymentUtrIdSubtitle => _t(
        'Linked to your payment QR — you can change it later in Profile',
        'Payment QR se linked — baad mein Profile se change kar sakte ho',
        'आपके पेमेंट QR से जुड़ा — बाद में प्रोफ़ाइल से बदल सकते हैं',
      );
  String get paymentDetails =>
      _t('Payment details', 'Payment details', 'भुगतान विवरण');
  String get replacePaymentQr =>
      _t('Replace Payment QR', 'Payment QR badlo', 'पेमेंट QR बदलें');
  String get uploadPaymentQr =>
      _t('Upload Payment QR', 'Payment QR upload karo', 'पेमेंट QR अपलोड करें');
  String get paymentQrUpdated => _t(
        'Payment QR updated',
        'Payment QR update ho gaya',
        'पेमेंट QR अपडेट हो गया',
      );
  String get currentPaymentQr =>
      _t('Current Payment QR', 'Current Payment QR', 'वर्तमान पेमेंट QR');
  String get tapToReplaceQr => _t(
        'Tap to replace with a new QR image',
        'Naya QR image ke liye tap karo',
        'नया QR इमेज लगाने के लिए टैप करें',
      );
  String get paymentQrSubtitle => _t(
        'UPI / payment QR for receiving orders',
        'Orders ke liye UPI / payment QR',
        'ऑर्डर के लिए UPI / पेमेंट QR',
      );
  String get shopPhotoSubtitle => _t(
        'Front view with signboard',
        'Signboard ke saath front view',
        'साइनबोर्ड के साथ सामने का दृश्य',
      );

  // —— Common extras ——
  String get close => _t('Close', 'Close', 'बंद करें');
  String get delete => _t('Delete', 'Delete', 'हटाएँ');
  String get later => _t('Later', 'Baad mein', 'बाद में');
  String get today => _t('Today', 'Aaj', 'आज');
  String get price => _t('Price', 'Price', 'कीमत');
  String get featured => _t('Featured', 'Featured', 'फ़ीचर्ड');
  String get live => _t('LIVE', 'LIVE', 'लाइव');
  String get offline => _t('Offline', 'Offline', 'ऑफ़लाइन');
  String get help => _t('Help', 'Help', 'सहायता');
  String get contactSupport =>
      _t('Contact Support', 'Support se contact karo', 'सहायता से संपर्क करें');
  String get laneCartVendors =>
      _t('Lane Cart Vendors', 'Lane Cart Vendors', 'लेन कार्ट विक्रेता');
  String get laneCartVendor =>
      _t('Lane Cart Vendor', 'Lane Cart Vendor', 'लेन कार्ट विक्रेता');
  String get newToLaneCart =>
      _t('New to Lane Cart?', 'Lane Cart pe naye ho?', 'लेन कार्ट पर नए हैं?');
  String get registerYourShop =>
      _t('Register Your Shop', 'Apni shop register karo', 'अपनी दुकान रजिस्टर करें');
  String get loginFailed => _t(
        'Login failed. Please try again.',
        'Login fail ho gaya. Phir try karo.',
        'लॉगिन असफल। कृपया फिर कोशिश करें।',
      );
  String get enterPasswordHint =>
      _t('Enter your password', 'Apna password daalo', 'अपना पासवर्ड डालें');

  // —— Pending approval ——
  String get applicationUnderReview => _t(
        'Application Under Review',
        'Application review mein hai',
        'आवेदन समीक्षा में है',
      );
  String get accessSoonBody => _t(
        'You will be able to access the app soon once your application is approved.',
        'Application approve hote hi app access mil jayega.',
        'आवेदन मंजूर होते ही ऐप एक्सेस मिल जाएगा।',
      );
  String get reviewWithin48Hours => _t(
        'We usually review applications within 48 working hours.',
        'Hum usually 48 working hours mein review karte hain.',
        'हम आमतौर पर 48 कार्य घंटों में समीक्षा करते हैं।',
      );
  String get checking => _t('Checking...', 'Checking...', 'जाँच हो रही है...');
  String get checkApprovalStatus => _t(
        'Check Approval Status',
        'Approval status check karo',
        'अनुमोदन स्थिति जाँचें',
      );
  String get stillWaitingApproval => _t(
        'Still waiting for admin approval',
        'Abhi bhi admin approval ka wait hai',
        'अभी भी एडमिन अनुमोदन की प्रतीक्षा है',
      );
  String get unableCheckApproval => _t(
        'Unable to check approval status',
        'Approval status check nahi ho paya',
        'अनुमोदन स्थिति जाँच नहीं हो सकी',
      );

  // —— Home ——
  String get allProducts =>
      _t('All Products', 'Saare products', 'सभी उत्पाद');
  String get shopTagline => _t(
        "Lucknow's authentic heritage craftsmanship",
        "Lucknow ki authentic heritage craftsmanship",
        'लखनऊ की प्रामाणिक विरासत शिल्पकला',
      );
  String get failedLoadHome => _t(
        'Failed to load home data',
        'Home data load nahi hua',
        'होम डेटा लोड नहीं हुआ',
      );
  String get deleteCategoryTitle =>
      _t('Delete category?', 'Category delete karein?', 'श्रेणी हटाएँ?');
  String get couldNotDeleteCategory => _t(
        'Could not delete category. Please try again.',
        'Category delete nahi hui. Phir try karo.',
        'श्रेणी हट नहीं सकी। कृपया फिर कोशिश करें।',
      );
  String get noProductsInCategory => _t(
        'No products in this category',
        'Is category mein koi product nahi',
        'इस श्रेणी में कोई उत्पाद नहीं',
      );
  String showingRecentProducts(int maxItems) => _t(
        'Showing $maxItems recent products. See Inventory for full catalog.',
        'Recent $maxItems products dikha rahe hain. Poori list Inventory mein hai.',
        'हाल के $maxItems उत्पाद दिख रहे हैं। पूरी सूची इन्वेंटरी में है।',
      );
  String get needHelpListings => _t(
        'Need help with your listings?',
        'Listings mein help chahiye?',
        'लिस्टिंग में मदद चाहिए?',
      );
  String get supportChowkBody => _t(
        'Our support team in the Chowk is ready to assist you with photography and cataloging.',
        'Chowk wali support team photography aur cataloging mein help ke liye ready hai.',
        'चौक की सहायता टीम फ़ोटोग्राफ़ी और कैटलॉग में मदद के लिए तैयार है।',
      );
  String get contactLaneCartSupport => _t(
        'Contact Lane Cart Support',
        'Lane Cart Support se baat karo',
        'लेन कार्ट सहायता से संपर्क करें',
      );
  String get addCategory =>
      _t('Add Category', 'Category add karo', 'श्रेणी जोड़ें');
  String get createCategory =>
      _t('Create Category', 'Category banao', 'श्रेणी बनाएँ');
  String get createCategorySubtitle => _t(
        'Create a product category for your shop',
        'Apni shop ke liye product category banao',
        'अपनी दुकान के लिए उत्पाद श्रेणी बनाएँ',
      );
  String get categoryDetails =>
      _t('Category details', 'Category details', 'श्रेणी विवरण');
  String get categoryName =>
      _t('Category name', 'Category ka naam', 'श्रेणी का नाम');
  String get categoryNameHint => _t(
        'e.g. Kurtas, Sarees, Jewelry',
        'jaise Kurtas, Sarees, Jewelry',
        'जैसे कुर्ते, साड़ियाँ, ज्वेलरी',
      );
  String get existingCategories =>
      _t('Existing categories', 'Existing categories', 'मौजूदा श्रेणियाँ');
  String get enterCategoryName => _t(
        'Please enter a category name',
        'Category name daalo',
        'कृपया श्रेणी का नाम डालें',
      );
  String get categoryNameMinChars => _t(
        'Name must be at least 2 characters',
        'Naam kam se kam 2 characters ka hona chahiye',
        'नाम कम से कम 2 अक्षर का होना चाहिए',
      );
  String get categoryAlreadyExists => _t(
        'This category already exists',
        'Ye category pehle se hai',
        'यह श्रेणी पहले से मौजूद है',
      );
  String get planLimitExceeded =>
      _t('Plan Limit Exceeded', 'Plan limit cross ho gayi', 'प्लान सीमा पार');
  String get whatToFix => _t('What to fix', 'Kya theek karna hai', 'क्या ठीक करें');
  String get deleteExtraFromInventory => _t(
        'Delete extra items from Inventory before adding new products or categories.',
        'Naye products/categories se pehle Inventory se extra items delete karo.',
        'नए उत्पाद/श्रेणियाँ जोड़ने से पहले इन्वेंटरी से अतिरिक्त आइटम हटाएँ।',
      );
  String get goToInventory =>
      _t('Go to Inventory', 'Inventory pe jao', 'इन्वेंटरी पर जाएँ');
  String catalogExceedsPlan(String planLabel) => _t(
        'Your catalog exceeds $planLabel plan limits. Please remove extra products or categories.',
        'Aapka catalog $planLabel plan ki limit se zyada hai. Extra products/categories hatao.',
        'आपका कैटलॉग $planLabel प्लान की सीमा से अधिक है। अतिरिक्त उत्पाद/श्रेणियाँ हटाएँ।',
      );
  String get subscriptionRequired =>
      _t('Subscription Required', 'Subscription zaroori hai', 'सदस्यता आवश्यक');
  String get subscriptionExpiredBody => _t(
        'Your subscription plan has expired and your account activity is temporarily disabled. Renew your plan to go online again.',
        'Subscription expire ho gayi hai aur account temporarily band hai. Online hone ke liye renew karo.',
        'आपकी सदस्यता समाप्त हो गई है और खाता अस्थायी रूप से बंद है। फिर ऑनलाइन होने के लिए नवीनीकरण करें।',
      );
  String subscriptionRequiredBody(int threshold) => _t(
        'You sold $threshold product units. Subscribe and complete payment to receive new orders and stay online.',
        'Aapne $threshold units bech liye. Naye orders ke liye subscribe karke payment complete karo.',
        'आपने $threshold इकाइयाँ बेच लीं। नए ऑर्डर पाने के लिए सदस्यता लेकर भुगतान पूरा करें।',
      );
  String subscriptionExpiringIn(String dayLabel) => _t(
        'Subscription expiring in $dayLabel',
        'Subscription $dayLabel mein expire hogi',
        'सदस्यता $dayLabel में समाप्त होगी',
      );
  String get oneDay => _t('1 day', '1 din', '1 दिन');
  String nDays(int days) => _t('$days days', '$days din', '$days दिन');
  String unitsSoldProgress(int sold, int threshold) => _t(
        '$sold/$threshold units sold',
        '$sold/$threshold units bik chuke',
        '$sold/$threshold इकाइयाँ बिक चुकीं',
      );
  String get oneMoreUnitAutoStart => _t(
        '1 more unit — subscription starts automatically',
        '1 unit aur — subscription auto start hogi',
        '1 इकाई और — सदस्यता अपने आप शुरू होगी',
      );
  String nMoreUnitsAutoStart(int remaining) => _t(
        '$remaining more units — subscription starts automatically',
        '$remaining units aur — subscription auto start hogi',
        '$remaining इकाइयाँ और — सदस्यता अपने आप शुरू होगी',
      );
  String get newOrdersPausedUntilActive => _t(
        'New orders are paused until subscription is active.',
        'Subscription active hone tak naye orders pause hain.',
        'सदस्यता सक्रिय होने तक नए ऑर्डर रुके हैं।',
      );
  String get reduceCatalogToGoOnline => _t(
        'Reduce catalog to plan limits to go online',
        'Online hone ke liye catalog plan limit tak lao',
        'ऑनलाइन होने के लिए कैटलॉग प्लान सीमा तक लाएँ',
      );
  String get renewToGetOnline =>
      _t('Renew to Get Online', 'Online hone ke liye renew karo', 'ऑनलाइन होने के लिए नवीनीकरण');
  String get subscribeNoNewOrders => _t(
        'Subscribe — no new orders until active',
        'Subscribe karo — active hone tak naye orders nahi',
        'सदस्यता लें — सक्रिय होने तक नए ऑर्डर नहीं',
      );
  String get newOrdersPaused =>
      _t('New orders paused', 'Naye orders pause hain', 'नए ऑर्डर रुके');
  String get accountActivityDisabled => _t(
        'Your Subscription plan has expired and your account activity is temporarily disabled',
        'Subscription expire hai aur account activity temporarily band hai',
        'सदस्यता समाप्त है और खाता गतिविधि अस्थायी रूप से बंद है',
      );

  // —— Orders extras ——
  String get shopOrders =>
      _t('Shop Orders', 'Shop Orders', 'दुकान के ऑर्डर');
  String get manageOrdersSubtitle => _t(
        'Manage your active and past customer orders',
        'Apne active aur purane customer orders manage karo',
        'अपने सक्रिय और पुराने ग्राहक ऑर्डर प्रबंधित करें',
      );
  String get todaysSales =>
      _t("Today's Sales", 'Aaj ki sales', 'आज की बिक्री');
  String get noOrdersInSection => _t(
        'No orders in this section',
        'Is section mein koi order nahi',
        'इस अनुभाग में कोई ऑर्डर नहीं',
      );
  String get failedLoadOrders => _t(
        'Failed to load orders',
        'Orders load nahi hue',
        'ऑर्डर लोड नहीं हुए',
      );
  String get failedUpdateOrder => _t(
        'Failed to update order',
        'Order update nahi hua',
        'ऑर्डर अपडेट नहीं हुआ',
      );
  String get markAsPreparing =>
      _t('Mark as Preparing', 'Preparing mark karo', 'तैयारी में चिह्नित करें');
  String get markAsReady =>
      _t('Mark as Ready', 'Ready mark karo', 'तैयार चिह्नित करें');
  String get handToDelivery =>
      _t('Hand to Delivery', 'Delivery ko do', 'डिलीवरी को सौंपें');
  String get waitingAdminApproval => _t(
        'Waiting for Admin Approval',
        'Admin approval ka wait',
        'एडमिन अनुमोदन की प्रतीक्षा',
      );
  String get approveReturnReceived => _t(
        'Approve Return Received',
        'Return receive approve karo',
        'वापसी प्राप्त मंजूर करें',
      );
  String get approveExchangeDelivered => _t(
        'Approve Exchange Delivered',
        'Exchange deliver approve karo',
        'एक्सचेंज डिलीवर मंजूर करें',
      );
  String get viewOrderDetails =>
      _t('View Order Details', 'Order details dekho', 'ऑर्डर विवरण देखें');
  String get forwardedByAdmin => _t(
        'Forwarded by Lane Cart Admin',
        'Lane Cart Admin ne forward kiya',
        'लेन कार्ट एडमिन ने अग्रेषित किया',
      );
  String get totalAmount =>
      _t('TOTAL AMOUNT', 'TOTAL AMOUNT', 'कुल राशि');
  String get cancelOrder =>
      _t('Cancel Order', 'Order cancel karo', 'ऑर्डर रद्द करें');
  String get orderedProducts =>
      _t('Ordered Products', 'Ordered products', 'ऑर्डर किए उत्पाद');
  String get paymentSummary =>
      _t('Payment Summary', 'Payment summary', 'भुगतान सारांश');
  String get subtotal => _t('Subtotal', 'Subtotal', 'सबटोटल');
  String get deliveryFee =>
      _t('Delivery Fee', 'Delivery fee', 'डिलीवरी शुल्क');
  String get free => _t('Free', 'Free', 'मुफ़्त');
  String get paymentMethod =>
      _t('Payment Method', 'Payment method', 'भुगतान विधि');
  String get paymentCodShort =>
      _t('Cash on Delivery', 'Cash on Delivery', 'कैश ऑन डिलीवरी');
  String get paymentCodDetail => _t(
        'Cash on Delivery — collect cash when delivered',
        'Cash on Delivery — delivery pe cash collect karo',
        'कैश ऑन डिलीवरी — डिलीवरी पर नकद लें',
      );
  String get paymentUpiPendingShort =>
      _t('UPI · Pending', 'UPI · Pending', 'UPI · पेंडिंग');
  String get paymentUpiPendingDetail => _t(
        'UPI — Lane Cart is verifying payment',
        'UPI — Lane Cart payment verify kar raha hai',
        'UPI — लेन कार्ट भुगतान सत्यापित कर रहा है',
      );
  String get paymentUpiPaidShort =>
      _t('UPI · Paid', 'UPI · Paid', 'UPI · भुगतान');
  String get paymentUpiPaidDetail => _t(
        'UPI — payment verified by Lane Cart',
        'UPI — Lane Cart ne payment verify kar diya',
        'UPI — लेन कार्ट ने भुगतान सत्यापित किया',
      );
  String get paymentUpiFailedShort =>
      _t('UPI · Failed', 'UPI · Failed', 'UPI · असफल');
  String get paymentUpiFailedDetail => _t(
        'UPI — payment failed / not received',
        'UPI — payment fail / receive nahi hua',
        'UPI — भुगतान असफल / प्राप्त नहीं',
      );
  String get orderUpdated =>
      _t('Order updated', 'Order update ho gaya', 'ऑर्डर अपडेट हो गया');
  String get writeReasonRequired => _t(
        'Write the reason (required)',
        'Reason likho (zaroori)',
        'कारण लिखें (आवश्यक)',
      );
  String get confirm => _t('Confirm', 'Confirm', 'पुष्टि करें');
  String get back => _t('Back', 'Back', 'वापस');
  String get statusNew => _t('NEW', 'NEW', 'नया');
  String get statusPreparing =>
      _t('PREPARING', 'PREPARING', 'तैयारी में');
  String get statusReady => _t('READY', 'READY', 'तैयार');
  String get statusOutForDelivery =>
      _t('OUT FOR DELIVERY', 'OUT FOR DELIVERY', 'डिलीवरी पर');
  String get statusDelivered =>
      _t('DELIVERED', 'DELIVERED', 'डिलीवर');
  String get statusCancelled =>
      _t('CANCELLED', 'CANCELLED', 'रद्द');
  String get statusReturnRequested =>
      _t('RETURN REQUESTED', 'RETURN REQUESTED', 'वापसी अनुरोध');
  String get statusReturned =>
      _t('RETURNED', 'RETURNED', 'वापस');
  String get statusExchangeRequested =>
      _t('EXCHANGE REQUESTED', 'EXCHANGE REQUESTED', 'एक्सचेंज अनुरोध');
  String get statusExchanged =>
      _t('EXCHANGED', 'EXCHANGED', 'एक्सचेंज');
  String get justNow => _t('Just now', 'Abhi abhi', 'अभी अभी');
  String get yesterday => _t('Yesterday', 'Kal', 'कल');
  String get paidViaLaneCart =>
      _t('Paid via Lane Cart', 'Lane Cart se paid', 'लेन कार्ट से भुगतान');
  String get allTimeOrders =>
      _t('All-Time Orders', 'Sab time ke orders', 'सभी समय के ऑर्डर');
  String get recentOrders =>
      _t('Recent Orders', 'Recent orders', 'हाल के ऑर्डर');
  String get productsSold =>
      _t('Products Sold', 'Products sold', 'बिके उत्पाद');
  String get ordersToday =>
      _t('Orders Today', 'Aaj ke orders', 'आज के ऑर्डर');
  String get accept => _t('Accept', 'Accept', 'स्वीकार');
  String get reject => _t('Reject', 'Reject', 'अस्वीकार');
  String get offerAccepted =>
      _t('Offer accepted', 'Offer accept ho gayi', 'ऑफ़र स्वीकार');
  String get offerRejected =>
      _t('Offer rejected', 'Offer reject ho gayi', 'ऑफ़र अस्वीकार');
  String get failedLoadPriceRequests => _t(
        'Failed to load price requests',
        'Price requests load nahi hue',
        'कीमत अनुरोध लोड नहीं हुए',
      );
  String get customerOffersSubtitle => _t(
        'Customer offers for your listed products',
        'Listed products pe customer offers',
        'आपके लिस्टेड उत्पादों पर ग्राहक ऑफ़र',
      );
  String pendingOffers(int count) => count == 1
      ? _t('1 pending offer', '1 pending offer', '1 लंबित ऑफ़र')
      : _t(
          '$count pending offers',
          '$count pending offers',
          '$count लंबित ऑफ़र',
        );
  String get priceRequestsEmpty => _t(
        'No price requests yet. When a customer slides away from the listed price, it shows up here.',
        'Abhi koi price request nahi. Customer listed price se slide karega to yahan dikhega.',
        'अभी कोई कीमत अनुरोध नहीं। जब ग्राहक लिस्टेड कीमत से स्लाइड करेगा, यहाँ दिखेगा।',
      );
  String get filterAll => _t('All', 'All', 'सभी');
  String get noOrdersInFilter => _t(
        'No orders in this filter',
        'Is filter mein koi order nahi',
        'इस फ़िल्टर में कोई ऑर्डर नहीं',
      );
  String get ordersReceivedSubtitle => _t(
        'Orders received through Lane Cart Admin',
        'Lane Cart Admin se mile orders',
        'लेन कार्ट एडमिन से मिले ऑर्डर',
      );
  String get productsSoldToday =>
      _t('Products Sold Today', 'Aaj bika products', 'आज बिके उत्पाद');
  String secsAgo(int n) =>
      _t('$n secs ago', '$n secs pehle', '$n सेकंड पहले');
  String minsAgo(int n) =>
      _t('$n mins ago', '$n mins pehle', '$n मिनट पहले');
  String hrsAgo(int n) =>
      _t('$n hrs ago', '$n hrs pehle', '$n घंटे पहले');
  String get oneDayAgo => _t('1 day ago', '1 din pehle', '1 दिन पहले');
  String daysAgo(int n) =>
      _t('$n days ago', '$n din pehle', '$n दिन पहले');
  String itemCount(int n) => n == 1
      ? _t('1 item', '1 item', '1 आइटम')
      : _t('$n items', '$n items', '$n आइटम');
  String orderMovedToPreparing(String id) => _t(
        '$id moved to Preparing',
        '$id Preparing mein gaya',
        '$id तैयारी में गया',
      );
  String orderMovedToReady(String id) => _t(
        '$id moved to Ready',
        '$id Ready ho gaya',
        '$id तैयार हो गया',
      );
  String orderHandedToDelivery(String id) => _t(
        '$id handed to delivery — admin approval pending',
        '$id delivery ko diya — admin approval pending',
        '$id डिलीवरी को सौंपा — एडमिन अनुमोदन लंबित',
      );
  String orderMarkedReturned(String id) => _t(
        '$id marked as returned',
        '$id returned mark ho gaya',
        '$id वापसी चिह्नित',
      );
  String orderMarkedExchanged(String id) => _t(
        '$id marked as exchanged',
        '$id exchanged mark ho gaya',
        '$id एक्सचेंज चिह्नित',
      );
  String orderMarkedAs(String id, String label) => _t(
        '$id marked as $label',
        '$id $label mark ho gaya',
        '$id $label चिह्नित',
      );
  String get cancelOrderTitle =>
      _t('Cancel order', 'Order cancel karo', 'ऑर्डर रद्द करें');
  String get adminNote => _t('Admin Note', 'Admin note', 'एडमिन नोट');
  String get cancellationReason =>
      _t('Cancellation Reason', 'Cancel reason', 'रद्दीकरण कारण');
  String get returnRequest =>
      _t('Return Request', 'Return request', 'वापसी अनुरोध');
  String get returnReason =>
      _t('Return Reason', 'Return reason', 'वापसी कारण');
  String get exchangeRequest =>
      _t('Exchange Request', 'Exchange request', 'एक्सचेंज अनुरोध');
  String get exchangeReason =>
      _t('Exchange Reason', 'Exchange reason', 'एक्सचेंज कारण');
  String get closureReasonTitle =>
      _t('Closure Reason', 'Closure reason', 'समापन कारण');
  String get deliveryApprovalPending => _t(
        'Delivery Approval Pending',
        'Delivery approval pending',
        'डिलीवरी अनुमोदन लंबित',
      );
  String get deliveryApprovalBody => _t(
        'The order has been handed to the delivery team. Status becomes Delivered after admin confirms delivery.',
        'Order delivery team ko hand off ho chuka hai. Admin confirm karega tab Delivered hoga.',
        'ऑर्डर डिलीवरी टीम को सौंप दिया गया है। एडमिन पैनल से डिलीवरी पुष्टि के बाद स्थिति डिलीवर होगी।',
      );
  String get issueWorkflow =>
      _t('Issue Workflow', 'Issue workflow', 'समस्या प्रक्रिया');
  String get issueWorkflowBody => _t(
        'Customer can request return/exchange within 30 minutes of delivery for damaged products only. After admin approval, you choose Return (pay Lane Cart UPI) or Exchange (receive product → send replacement → admin marks delivered).',
        'Customer delivery ke 30 minute ke andar sirf damaged product pe return/exchange request kar sakta hai. Admin approve ke baad aap Return (Lane Cart UPI pay) ya Exchange (receive → send → admin delivered mark) choose karoge.',
        'ग्राहक डिलीवरी के 30 मिनट में सिर्फ क्षतिग्रस्त उत्पाद पर रिटर्न/एक्सचेंज माँग सकता है। एडमिन अनुमोदन के बाद आप रिटर्न (लेन कार्ट UPI भुगतान) या एक्सचेंज (प्राप्त → भेजें → एडमिन डिलीवर) चुनेंगे।',
      );
  String closedOn(String when) =>
      _t('Closed on $when', '$when ko close hua', '$when को बंद');
  String requestedOn(String when) =>
      _t('Requested on $when', '$when ko request hui', '$when को अनुरोध');
  String get cancelledByYou =>
      _t('Cancelled by you', 'Aapne cancel kiya', 'आपने रद्द किया');
  String get requestedByYou =>
      _t('Requested by you', 'Aapne request ki', 'आपने अनुरोध किया');
  String get cancelledByLaneCart =>
      _t('Cancelled by Lane Cart', 'Lane Cart ne cancel kiya', 'लेन कार्ट ने रद्द किया');
  String get requestedByLaneCart =>
      _t('Requested by Lane Cart', 'Lane Cart ne request ki', 'लेन कार्ट ने अनुरोध किया');
  String get cancelledByCustomer =>
      _t('Cancelled by customer', 'Customer ne cancel kiya', 'ग्राहक ने रद्द किया');
  String get requestedByCustomer =>
      _t('Requested by customer', 'Customer ne request ki', 'ग्राहक ने अनुरोध किया');
  String byActor(String actor) => _t('by $actor', '$actor ne', '$actor द्वारा');
  String get totalAmountTitle =>
      _t('Total Amount', 'Total amount', 'कुल राशि');
  String get statusCancelledLabel =>
      _t('cancelled', 'cancelled', 'रद्द');
  String get statusReturnedLabel =>
      _t('returned', 'returned', 'वापस');
  String get statusExchangedLabel =>
      _t('exchanged', 'exchanged', 'एक्सचेंज');
  String get statusUpdatedLabel =>
      _t('updated', 'updated', 'अपडेट');
  String get noCategoriesAddBelow => _t(
        'No categories yet — add one below',
        'Abhi koi category nahi — neeche add karo',
        'अभी कोई श्रेणी नहीं — नीचे जोड़ें',
      );
  String get opening => _t('Opening...', 'Opening...', 'खुल रहा है...');
  String get outOfStockUpper =>
      _t('OUT OF STOCK', 'OUT OF STOCK', 'स्टॉक खत्म');
  String stockLeft(int n) =>
      _t('$n left', '$n bache', '$n बचे');
  String inventoryItems(int count) =>
      _t('$count Items', '$count items', '$count आइटम');

  // —— Inventory extras ——
  String get allItems => _t('All Items', 'Saare items', 'सभी आइटम');
  String get allCategories =>
      _t('All Categories', 'Saari categories', 'सभी श्रेणियाँ');
  String get totalInventory =>
      _t('Total Inventory', 'Total inventory', 'कुल इन्वेंटरी');
  String get noProductsFound =>
      _t('No products found', 'Koi product nahi mila', 'कोई उत्पाद नहीं मिला');
  String get searchProductsHint => _t(
        'Search products, SKUs...',
        'Products, SKU dhundo...',
        'उत्पाद, SKU खोजें...',
      );
  String get restockNeeded =>
      _t('Restock needed', 'Restock chahiye', 'रीस्टॉक चाहिए');
  String get failedLoadInventory => _t(
        'Failed to load inventory',
        'Inventory load nahi hui',
        'इन्वेंटरी लोड नहीं हुई',
      );
  String get productInformation =>
      _t('Product Information', 'Product information', 'उत्पाद जानकारी');
  String get productPhotos =>
      _t('Product Photos', 'Product photos', 'उत्पाद फ़ोटो');
  String get listNewProduct =>
      _t('List a New Product', 'Naya product add karo', 'नया उत्पाद जोड़ें');
  String get productNameRequired =>
      _t('Product Name *', 'Product Name *', 'उत्पाद नाम *');
  String get categoryRequired =>
      _t('Category *', 'Category *', 'श्रेणी *');
  String get saveChanges =>
      _t('Save Changes', 'Changes save karo', 'परिवर्तन सेव करें');
  String get addPhoto => _t('Add Photo', 'Photo add karo', 'फ़ोटो जोड़ें');
  String get chooseFromGallery =>
      _t('Choose from gallery', 'Gallery se choose karo', 'गैलरी से चुनें');
  String get takeAPhoto =>
      _t('Take a photo', 'Photo lo', 'फ़ोटो लें');
  String get addProductPhoto =>
      _t('Add product photo', 'Product photo add karo', 'उत्पाद फ़ोटो जोड़ें');
  String get selectCategoryHint => _t(
        "e.g. Women's Clothing, Accessories",
        "jaise Women's Clothing, Accessories",
        'जैसे कपड़े, गहने, जनरल स्टोर',
      );
  String get noCategoriesYet => _t(
        'No categories yet. Add one first.',
        'Abhi koi category nahi. Pehle ek add karo.',
        'अभी कोई श्रेणी नहीं। पहले एक जोड़ें।',
      );
  String get temporarilyUnavailable => _t(
        'Temporarily unavailable',
        'Temporarily unavailable',
        'अस्थायी रूप से अनुपलब्ध',
      );
  String get readyToFeature =>
      _t('Ready to feature', 'Feature ke liye ready', 'फ़ीचर के लिए तैयार');
  String get hidden => _t('Hidden', 'Hidden', 'छिपा');
  String get edit => _t('Edit', 'Edit', 'संपादित');

  // —— Landing extras ——
  String get professionalPhotography => _t(
        'Professional Photography',
        'Professional Photography',
        'प्रोफ़ेशनल फ़ोटोग्राफ़ी',
      );
  String get professionalPhotographyBody => _t(
        'Get products shot professionally to stand out online.',
        'Products ki professional photos se online stand out karo.',
        'ऑनलाइन अलग दिखने के लिए उत्पादों की प्रोफ़ेशनल फ़ोटो करवाएँ।',
      );
  String get smartLogistics =>
      _t('Smart Logistics', 'Smart Logistics', 'स्मार्ट लॉजिस्टिक्स');
  String get smartLogisticsBody => _t(
        'Hand off orders to delivery partners for doorstep delivery.',
        'Orders delivery partners ko do — doorstep delivery.',
        'डोरस्टेप डिलीवरी के लिए ऑर्डर डिलीवरी पार्टनर को सौंपें।',
      );
  String get buildLocalTrust =>
      _t('Build Local Trust', 'Local trust banao', 'स्थानीय विश्वास बनाएँ');
  String get buildLocalTrustBody => _t(
        'Connect with nearby customers who trust local shops.',
        'Local shops pe trust karne wale nearby customers se judo.',
        'स्थानीय दुकानों पर भरोसा करने वाले पास के ग्राहकों से जुड़ें।',
      );
  String get empoweringVendors => _t(
        'Empowering local vendors to sell online and deliver to customers nearby.',
        'Local vendors ko online bechne aur nearby deliver karne mein madad.',
        'स्थानीय विक्रेताओं को ऑनलाइन बेचने और पास डिलीवर करने में सक्षम बनाना।',
      );
  String get guidance => _t('GUIDANCE', 'GUIDANCE', 'मार्गदर्शन');
  String get guidanceBody => _t(
        'Use the product links below to learn about Lane Cart, view plans, or reach our support team.',
        'Neeche links se Lane Cart jaano, plans dekho, ya support se baat karo.',
        'नीचे लिंक से लेन कार्ट जानें, प्लान देखें, या सहायता से संपर्क करें।',
      );
  String get product => _t('PRODUCT', 'PRODUCT', 'उत्पाद');
  String get whyLaneCart =>
      _t('Why Lane Cart', 'Why Lane Cart', 'लेन कार्ट क्यों');
  String get pricingPlans =>
      _t('Pricing Plans', 'Pricing plans', 'मूल्य प्लान');
  String get importantNote =>
      _t('Important Note', 'Zaroori note', 'महत्वपूर्ण नोट');
  String get choosePathSuccess => _t(
        'Choose Your Path to Success',
        'Success ka apna plan choose karo',
        'सफलता का अपना रास्ता चुनें',
      );
  String get selectPlanFits => _t(
        'Select a plan that fits your shop growth.',
        'Apni shop ke hisaab se plan select karo.',
        'अपनी दुकान की वृद्धि के अनुसार प्लान चुनें।',
      );
  String get perMonth => _t('per month', 'per month', 'प्रति माह');
  String get loginToContinue =>
      _t('Login to continue', 'Continue ke liye login karo', 'जारी रखने के लिए लॉगिन');
  String get loginToChoosePlan => _t(
        'Please login to choose or upgrade a subscription plan.',
        'Plan choose/upgrade ke liye login karo.',
        'प्लान चुनने या अपग्रेड करने के लिए लॉगिन करें।',
      );
  String get basicPlan => _t('Basic', 'Basic', 'बेसिक');
  String get standardPlan => _t('Standard', 'Standard', 'स्टैंडर्ड');
  String get goldPlan => _t('Gold', 'Gold', 'गोल्ड');
  String get bestBadge => _t('BEST', 'BEST', 'बेस्ट');

  // —— Profile / password / photo ——
  String get unableUpdatePhoto => _t(
        'Unable to update profile photo',
        'Profile photo update nahi hui',
        'प्रोफ़ाइल फ़ोटो अपडेट नहीं हो सकी',
      );
  String get changeProfilePhoto => _t(
        'Change Profile Photo',
        'Profile photo badlo',
        'प्रोफ़ाइल फ़ोटो बदलें',
      );
  String get saveProfilePhoto => _t(
        'Save Profile Photo',
        'Profile photo save karo',
        'प्रोफ़ाइल फ़ोटो सेव करें',
      );
  String get removePhoto =>
      _t('Remove photo', 'Photo hatao', 'फ़ोटो हटाएँ');
  String get accountSecurity =>
      _t('Account Security', 'Account security', 'खाता सुरक्षा');
  String get currentPassword =>
      _t('Current Password', 'Current password', 'वर्तमान पासवर्ड');
  String get newPassword =>
      _t('New Password', 'New password', 'नया पासवर्ड');
  String get confirmPassword =>
      _t('Confirm Password', 'Confirm password', 'पासवर्ड पुष्टि');
  String get updatePassword =>
      _t('Update Password', 'Password update karo', 'पासवर्ड अपडेट करें');
  String get totalSales =>
      _t('Total Sales', 'Total sales', 'कुल बिक्री');
  String get lifetimeSales =>
      _t('Lifetime Sales', 'Lifetime sales', 'आजीवन बिक्री');
  String get lastMonth => _t('Last Month', 'Last month', 'पिछला महीना');
  String get ordersCompleted =>
      _t('Orders Completed', 'Orders complete', 'पूर्ण ऑर्डर');
  String get monthlyBreakdown =>
      _t('Monthly Breakdown', 'Monthly breakdown', 'मासिक विवरण');
  String get noSalesInPeriod => _t(
        'No sales in this period',
        'Is period mein sales nahi',
        'इस अवधि में बिक्री नहीं',
      );
  String get activePlan => _t('ACTIVE PLAN', 'ACTIVE PLAN', 'सक्रिय प्लान');
  String get expiredPlan =>
      _t('EXPIRED PLAN', 'EXPIRED PLAN', 'समाप्त प्लान');
  String get renewPlan =>
      _t('Renew plan', 'Plan renew karo', 'प्लान नवीनीकरण');
  String get buyAgain => _t('Buy Again', 'Phir se kharido', 'फिर खरीदें');
  String get chooseAPlan =>
      _t('Choose a plan', 'Plan choose karo', 'प्लान चुनें');
  String get otherPlans => _t('Other Plans', 'Other plans', 'अन्य प्लान');
  String get viewQrPay =>
      _t('View QR & Pay', 'QR dekho & pay karo', 'QR देखें और भुगतान करें');
  String get payGetApproval => _t(
        'Pay & Get Approval',
        'Pay karo & approval lo',
        'भुगतान करें और अनुमोदन लें',
      );
  String get emailCopied => _t(
        'Email copied to clipboard',
        'Email clipboard pe copy ho gaya',
        'ईमेल क्लिपबोर्ड पर कॉपी हो गया',
      );

  // —— Home / category extras ——
  String get outOfStockBadge =>
      _t('OUT OF STOCK', 'OUT OF STOCK', 'स्टॉक खत्म');
  String deleteCategoryWithProducts(String name, int count) => _t(
        '"$name" has $count product(s). Remove those products first, then delete the category.',
        '"$name" mein $count product(s) hain. Pehle products hatao, phir category delete karo.',
        '"$name" में $count उत्पाद हैं। पहले उत्पाद हटाएँ, फिर श्रेणी हटाएँ।',
      );
  String deleteCategoryConfirm(String name) => _t(
        'Delete "$name"? This cannot be undone.',
        '"$name" delete karein? Ye undo nahi ho sakta.',
        '"$name" हटाएँ? यह वापस नहीं हो सकता।',
      );
  String categoryAdded(String name) => _t(
        'Category "$name" added',
        'Category "$name" add ho gayi',
        'श्रेणी "$name" जोड़ी गई',
      );
  String categoryDeleted(String name) => _t(
        'Category "$name" deleted',
        'Category "$name" delete ho gayi',
        'श्रेणी "$name" हटाई गई',
      );
  String get unableDeleteCategoryRefresh => _t(
        'Unable to delete this category. Pull to refresh and try again.',
        'Category delete nahi hui. Refresh karke phir try karo.',
        'श्रेणी हट नहीं सकी। रिफ़्रेश करके फिर कोशिश करें।',
      );
  String categoriesUsed(int current, int max) => _t(
        '$current / $max categories used',
        '$current / $max categories use ho chuki',
        '$current / $max श्रेणियाँ उपयोग में',
      );
  String planCategoriesLimit(String planLabel, int max) => _t(
        '$planLabel plan allows only $max categories',
        '$planLabel plan mein sirf $max categories allowed hain',
        '$planLabel प्लान में केवल $max श्रेणियाँ',
      );

  // —— Landing extras ——
  String get landingSubscriptionNoteBody => _t(
        'Your first 10 product units sold are on the free plan (one order or many). '
            'After that, subscription is required automatically to keep your shop online.',
        'Pehle 10 product units free plan par hain (ek ya zyada orders). '
            'Uske baad shop online rakhne ke liye subscription automatically zaroori hai.',
        'पहले 10 उत्पाद इकाइयाँ मुफ़्त प्लान पर हैं (एक या अधिक ऑर्डर)। '
            'उसके बाद दुकान ऑनलाइन रखने के लिए सदस्यता अपने आप ज़रूरी है।',
      );
  String getPlan(String planName) => _t(
        'Get $planName',
        '$planName lo',
        '$planName लें',
      );
  String get footerCopyright => _t(
        '© 2026 Lane Cart Vendors. All rights reserved.',
        '© 2026 Lane Cart Vendors. Sab rights reserved.',
        '© 2026 Lane Cart Vendors. सर्वाधिकार सुरक्षित।',
      );

  // —— Register validation / hints ——
  String get pleaseEnterShopName => _t(
        'Please enter shop name',
        'Shop name daalo',
        'कृपया दुकान का नाम डालें',
      );
  String get pleaseSelectBusinessCategory => _t(
        'Please select a business category',
        'Business category select karo',
        'कृपया व्यवसाय श्रेणी चुनें',
      );
  String get pleaseSelectMarketLocation => _t(
        'Please select a market location',
        'Market location select karo',
        'कृपया बाज़ार स्थान चुनें',
      );
  String get pleaseEnterMarketLocation => _t(
        'Please enter market location',
        'Market location daalo',
        'कृपया बाज़ार स्थान दर्ज करें',
      );
  String get marketLocationHint => _t(
        'e.g. Aminabad, Chowk, Hazratganj',
        'jaise Aminabad, Chowk, Hazratganj',
        'जैसे अमीनाबाद, चौक, हजरतगंज',
      );
  String get pleaseEnterOwnerName => _t(
        'Please enter owner name',
        'Owner name daalo',
        'कृपया मालिक का नाम डालें',
      );
  String get pleaseEnterValidMobile => _t(
        'Please enter a valid 10-digit mobile number',
        'Sahi 10-digit mobile number daalo',
        'कृपया सही 10-अंकीय मोबाइल नंबर डालें',
      );
  String get couldNotOpenGallery => _t(
        'Could not open gallery. Please try again.',
        'Gallery nahi khuli. Phir try karo.',
        'गैलरी नहीं खुल सकी। कृपया फिर कोशिश करें।',
      );
  String get photoSelectedFromGallery => _t(
        'Photo selected from gallery',
        'Gallery se photo select ho gayi',
        'गैलरी से फ़ोटो चुनी गई',
      );
  String get qrSelectedFromGallery => _t(
        'QR selected from gallery',
        'Gallery se QR select ho gaya',
        'गैलरी से QR चुना गया',
      );
  String get openingGallery =>
      _t('Opening gallery...', 'Gallery khul rahi hai...', 'गैलरी खुल रही है...');
  String get aminabadOnlyNotice => _t(
        'We are currently available only in Aminabad market, but will soon be arriving in your market. We are sorry for your disappointment.',
        'Abhi sirf Aminabad market mein available hain, jaldi aapke market mein bhi aayenge. Sorry for disappointment.',
        'हम अभी केवल अमीनाबाद बाज़ार में उपलब्ध हैं, जल्द ही आपके बाज़ार में भी आएँगे। असुविधा के लिए खेद है।',
      );
  String get registerTermsBlurb => _t(
        "By submitting, you agree to Lane Cart's Terms of Service and Privacy Policy. Your registration will be reviewed within 48 working hours.",
        'Submit karke aap Lane Cart Terms aur Privacy Policy se agree karte ho. Registration 48 working hours mein review hogi.',
        'जमा करके आप लेन कार्ट की सेवा शर्तों और गोपनीयता नीति से सहमत हैं। पंजीकरण 48 कार्य घंटों में समीक्षा होगी।',
      );
  String get bySubmittingYouAgree => _t(
        'By submitting, you agree to our ',
        'Submit karke aap agree karte ho: ',
        'जमा करके आप सहमत हैं: ',
      );
  String get termsOfService =>
      _t('Terms of Service', 'Terms of Service', 'सेवा की शर्तें');
  String get privacyPolicy =>
      _t('Privacy Policy', 'Privacy Policy', 'गोपनीयता नीति');
  String get registrationReviewNote => _t(
        'Your registration will be reviewed within 48 working hours.',
        'Registration 48 working hours mein review hogi.',
        'पंजीकरण 48 कार्य घंटों में समीक्षा होगी।',
      );
  String get openInBrowser =>
      _t('Open in browser', 'Browser mein kholo', 'ब्राउज़र में खोलें');
  String get policiesAndGuidelines => _t(
        'Policies & guidelines',
        'Policies & guidelines',
        'नीतियाँ और दिशानिर्देश',
      );
  String get selectMarketHint =>
      _t('Select Market', 'Market select karo', 'बाज़ार चुनें');
  String get shopNameExampleHint => _t(
        'e.g. Aminabad Chikan Emporium',
        'jaise Aminabad Chikan Emporium',
        'जैसे अमीनाबाद चिकन एम्पोरियम',
      );
  String get fullLegalNameHint =>
      _t('Full legal name', 'Poora legal naam', 'पूरा कानूनी नाम');
  String get mobilePlaceholder =>
      _t('+91 00000 00000', '+91 00000 00000', '+91 00000 00000');
  String get loggedInPendingApproval => _t(
        'You are now logged in. Full app access unlocks after admin approval.',
        'Ab login ho gaye ho. Admin approve karega tab full access milega.',
        'अब लॉगिन हो गए। एडमिन मंज़ूरी के बाद पूरा एक्सेस मिलेगा।',
      );
  String get registrationFailed => _t(
        'Registration failed. Please try again.',
        'Registration fail ho gayi. Phir try karo.',
        'पंजीकरण असफल। कृपया फिर कोशिश करें।',
      );
  String get vendorPortal =>
      _t('Vendor Portal', 'Vendor Portal', 'विक्रेता पोर्टल');
  String get loginTagline => _t(
        'Apne Sheher Ki Dukaan, 60 Minutes Me',
        'Apne Sheher Ki Dukaan, 60 Minutes Me',
        'अपने शहर की दुकान, 60 मिनट में',
      );
  String get lucknowDigitalPride => _t(
        "LUCKNOW'S DIGITAL PRIDE",
        "LUCKNOW'S DIGITAL PRIDE",
        'लखनऊ की डिजिटल गर्व',
      );
  String get tenDigitMobileHint => _t(
        '10-digit mobile number',
        '10-digit mobile number',
        '10-अंकीय मोबाइल नंबर',
      );
  String get supportLabel =>
      _t('Support', 'Support', 'सहायता');

  // —— Password extras ——
  String get pleaseEnterCurrentPassword => _t(
        'Please enter your current password',
        'Apna current password daalo',
        'कृपया अपना वर्तमान पासवर्ड डालें',
      );
  String get newPasswordMinLength => _t(
        'New password must be at least 6 characters',
        'Naya password kam se kam 6 characters ka hona chahiye',
        'नया पासवर्ड कम से कम 6 अक्षर का होना चाहिए',
      );
  String get newPasswordsDoNotMatch => _t(
        'New passwords do not match',
        'Naye passwords match nahi kar rahe',
        'नए पासवर्ड मेल नहीं खाते',
      );
  String get newPasswordMustDiffer => _t(
        'New password must be different from current password',
        'Naya password current se alag hona chahiye',
        'नया पासवर्ड वर्तमान से अलग होना चाहिए',
      );
  String get passwordChangedSuccess => _t(
        'Password changed successfully',
        'Password successfully badal gaya',
        'पासवर्ड सफलतापूर्वक बदला गया',
      );
  String get unableChangePassword => _t(
        'Unable to change password. Please try again.',
        'Password change nahi hua. Phir try karo.',
        'पासवर्ड बदला नहीं जा सका। कृपया फिर कोशिश करें।',
      );
  String get updateLoginPassword => _t(
        'Update your login password',
        'Apna login password update karo',
        'अपना लॉगिन पासवर्ड अपडेट करें',
      );
  String get passwordAdminSync => _t(
        'Your new password will also update in the admin panel',
        'Naya password admin panel mein bhi update hoga',
        'आपका नया पासवर्ड एडमिन पैनल में भी अपडेट होगा',
      );
  String get enterCurrentPasswordHint => _t(
        'Enter current password',
        'Current password daalo',
        'वर्तमान पासवर्ड डालें',
      );
  String get atLeast6CharsHint =>
      _t('At least 6 characters', 'Kam se kam 6 characters', 'कम से कम 6 अक्षर');
  String get reEnterNewPasswordHint => _t(
        'Re-enter new password',
        'Naya password dobara daalo',
        'नया पासवर्ड दोबारा डालें',
      );
  String get confirmNewPasswordLabel => _t(
        'Confirm New Password',
        'Naya password confirm karo',
        'नया पासवर्ड पुष्टि',
      );

  // —— Edit shop extras ——
  String get pleaseEnterYourShopName => _t(
        'Please enter your shop name',
        'Apna shop name daalo',
        'कृपया अपनी दुकान का नाम डालें',
      );
  String get pleaseEnterShopLocation => _t(
        'Please enter your shop location',
        'Shop location daalo',
        'कृपया दुकान का स्थान डालें',
      );
  String get unableSaveShopDetails => _t(
        'Unable to save shop details. Please try again.',
        'Shop details save nahi hui. Phir try karo.',
        'दुकान विवरण सेव नहीं हो सके। कृपया फिर कोशिश करें।',
      );
  String get shopProfile =>
      _t('Shop Profile', 'Shop Profile', 'दुकान प्रोफ़ाइल');
  String get updateInfoVisibleCustomers => _t(
        'Update information visible to customers',
        'Customers ko dikhne wali info update karo',
        'ग्राहकों को दिखने वाली जानकारी अपडेट करें',
      );
  String get shopAddress =>
      _t('Shop Address', 'Shop Address', 'दुकान का पता');
  String get shopDescription =>
      _t('Shop Description', 'Shop Description', 'दुकान विवरण');
  String get shopAddressHint => _t(
        'Aminabad Market, Lucknow, UP',
        'Aminabad Market, Lucknow, UP',
        'अमीनाबाद बाज़ार, लखनऊ, UP',
      );
  String get shopDescriptionHint => _t(
        'Tell customers about your shop...',
        'Customers ko apni shop ke baare mein batao...',
        'ग्राहकों को अपनी दुकान के बारे में बताएँ...',
      );
  String get shopNameChikanHint => _t(
        "e.g. Sharma Ji's Chikan",
        "jaise Sharma Ji ki Chikan",
        'जैसे शर्मा जी की चिकन',
      );

  // —— Profile photo sheet ——
  String get chooseNewProfilePhoto => _t(
        'Choose a new shop profile picture',
        'Nayi shop profile photo choose karo',
        'नई दुकान प्रोफ़ाइल फ़ोटो चुनें',
      );
  String get newPhotoSelected =>
      _t('New photo selected', 'Nayi photo select hui', 'नई फ़ोटो चुनी गई');
  String get currentProfilePhoto => _t(
        'Current profile photo',
        'Current profile photo',
        'वर्तमान प्रोफ़ाइल फ़ोटो',
      );
  String get pickExistingPhotoSubtitle => _t(
        'Pick an existing photo from your device',
        'Device se pehle se photo choose karo',
        'अपने डिवाइस से मौजूदा फ़ोटो चुनें',
      );
  String get takePhotoCameraSubtitle => _t(
        'Use your camera to capture a new picture',
        'Camera se nayi photo lo',
        'नई तस्वीर के लिए कैमरा इस्तेमाल करें',
      );
  String get removePhotoTitle =>
      _t('Remove Photo', 'Photo hatao', 'फ़ोटो हटाएँ');
  String get defaultLogoSubtitle => _t(
        'Go back to the default Lane Cart logo',
        'Default Lane Cart logo pe wapas jao',
        'डिफ़ॉल्ट लेन कार्ट लोगो पर वापस जाएँ',
      );
  String get couldNotPickImage => _t(
        'Could not pick image. Please try again.',
        'Image pick nahi hui. Phir try karo.',
        'छवि चुन नहीं सकी। कृपया फिर कोशिश करें।',
      );

  // —— Total sales ——
  String get thisYear => _t('This Year', 'Is saal', 'इस वर्ष');
  String totalRevenueSubtitle(String amount) => _t(
        '₹$amount total revenue',
        '₹$amount total revenue',
        '₹$amount कुल राजस्व',
      );
  String ordersCompletedCount(int count) => _t(
        '$count orders completed',
        '$count orders complete',
        '$count ऑर्डर पूर्ण',
      );

  // —— Help chrome ——
  String get faqHeading => _t(
        'Frequently Asked Questions',
        'Frequently Asked Questions',
        'अक्सर पूछे जाने वाले प्रश्न',
      );
  String get policiesHeading =>
      _t('Policies & Guidelines', 'Policies & Guidelines', 'नीतियाँ और दिशानिर्देश');
  String get tapPolicySubtitle => _t(
        'Tap a policy to read details. Only one section stays open at a time.',
        'Policy tap karke details padho. Ek time pe ek hi section open rahega.',
        'विवरण पढ़ने के लिए नीति टैप करें। एक समय में केवल एक अनुभाग खुला रहेगा।',
      );
  String get welcomeToLaneCart => _t(
        'Welcome to Lane Cart',
        'Lane Cart mein welcome',
        'लेन कार्ट में स्वागत है',
      );
  String get weAreHereToHelp =>
      _t('We are here to help', 'Hum madad ke liye hain', 'हम मदद के लिए हैं');
  String get supportHeroBody => _t(
        'Reach our support team for account, orders, or policy questions. Browse policies below for quick answers.',
        'Account, orders ya policy ke liye support team se baat karo. Neeche policies dekho quick answers ke liye.',
        'खाता, ऑर्डर या नीति प्रश्नों के लिए सहायता टीम से संपर्क करें। त्वरित उत्तर के लिए नीचे नीतियाँ देखें।',
      );

  // —— Subscription settings extras ——
  String get renewBeforePlanEnds => _t(
        'Renew before your plan ends',
        'Plan khatam hone se pehle renew karo',
        'प्लान समाप्त होने से पहले नवीनीकरण करें',
      );
  String validUntilDate(int day, String month, int year) => _t(
        'Valid until $day $month $year',
        '$day $month $year tak valid',
        '$day $month $year तक वैध',
      );
  String get previousPlanExpired => _t(
        'Your previous plan has expired',
        'Aapka purana plan expire ho gaya',
        'आपका पिछला प्लान समाप्त हो गया',
      );
  String get completePaymentToActivate => _t(
        'Complete payment to activate this plan',
        'Plan activate karne ke liye payment complete karo',
        'यह प्लान सक्रिय करने के लिए भुगतान पूरा करें',
      );
  String firstTimeSubscriptionBannerFor(int threshold) => _t(
        'You sold $threshold product units on the free plan. Choose your first subscription plan below to go online.',
        'Free plan pe $threshold units bech liye. Online hone ke liye neeche pehla subscription plan choose karo.',
        'मुफ़्त प्लान पर $threshold इकाइयाँ बेचीं। ऑनलाइन होने के लिए नीचे पहला सदस्यता प्लान चुनें।',
      );
  String get firstTimeSubscriptionBanner => firstTimeSubscriptionBannerFor(10);
  String paymentPendingForPlan(String plan) => _t(
        'Payment pending for $plan plan',
        '$plan plan ke liye payment pending hai',
        '$plan प्लान के लिए भुगतान लंबित',
      );
  String get scanQrSubmitUtr => _t(
        'Scan QR, pay, then submit UTR on the payment screen for admin verification.',
        'QR scan karo, pay karo, phir payment screen pe UTR submit karo admin verification ke liye.',
        'QR स्कैन करें, भुगतान करें, फिर एडमिन सत्यापन के लिए भुगतान स्क्रीन पर UTR जमा करें।',
      );
  String get viewPendingPayment =>
      _t('View pending payment', 'Pending payment dekho', 'लंबित भुगतान देखें');
  String subscribeToPlanName(String name) => _t(
        'Subscribe to $name',
        '$name pe subscribe karo',
        '$name की सदस्यता लें',
      );
  String upgradeToPlanName(String name) =>
      _t('Upgrade to $name', '$name pe upgrade karo', '$name में अपग्रेड');
  String switchToPlanName(String name) =>
      _t('Switch to $name', '$name pe switch karo', '$name पर स्विच');
  String selectPlanName(String name) =>
      _t('Select $name', '$name select karo', '$name चुनें');
  String get choosePlanPaySubtitle => _t(
        'Select a plan, pay via QR, then submit UTR to send request to admin',
        'Plan select karo, QR se pay karo, phir UTR submit karke admin ko request bhejo',
        'प्लान चुनें, QR से भुगतान करें, फिर एडमिन को अनुरोध भेजने के लिए UTR जमा करें',
      );

  // —— Subscription payment ——
  String get unableLoadPaymentDetails => _t(
        'Unable to load payment details. Please try again.',
        'Payment details load nahi hui. Phir try karo.',
        'भुगतान विवरण लोड नहीं हो सके। कृपया फिर कोशिश करें।',
      );
  String get utrWaitingApproval => _t(
        'UTR submitted — waiting for admin approval',
        'UTR submit ho gaya — admin approval ka wait',
        'UTR जमा — एडमिन अनुमोदन की प्रतीक्षा',
      );
  String get completePaymentSubmitUtr => _t(
        'Complete payment and submit your UTR for verification',
        'Payment complete karo aur UTR submit karo verification ke liye',
        'भुगतान पूरा करें और सत्यापन के लिए UTR जमा करें',
      );
  String planNowActive(String plan) => _t(
        '$plan plan is now active',
        '$plan plan ab active hai',
        '$plan प्लान अब सक्रिय है',
      );
  String get subscriptionRequestRejected => _t(
        'Subscription request was rejected or cancelled',
        'Subscription request reject ya cancel ho gayi',
        'सदस्यता अनुरोध अस्वीकार या रद्द हो गया',
      );
  String get unableCancelRequest => _t(
        'Unable to cancel request',
        'Request cancel nahi ho payi',
        'अनुरोध रद्द नहीं हो सका',
      );
  String get enterUtrFromUpi => _t(
        'Enter the UTR / transaction ID from your UPI app',
        'UPI app se UTR / transaction ID daalo',
        'अपने UPI app से UTR / लेनदेन ID डालें',
      );
  String get requestSentWithUtr => _t(
        'Request sent to admin with UTR. Waiting for verification.',
        'UTR ke saath admin ko request bhej di. Verification ka wait.',
        'UTR के साथ एडमिन को अनुरोध भेजा। सत्यापन की प्रतीक्षा।',
      );
  String get unableSubmitUtr => _t(
        'Unable to submit UTR. Please try again.',
        'UTR submit nahi hua. Phir try karo.',
        'UTR जमा नहीं हो सका। कृपया फिर कोशिश करें।',
      );
  String get paymentLinkNotReady => _t(
        'Payment link is not ready. Please try again.',
        'Payment link ready nahi hai. Phir try karo.',
        'भुगतान लिंक तैयार नहीं है। कृपया फिर कोशिश करें।',
      );
  String get noUpiAppFound => _t(
        'No UPI app found. Scan the QR code instead.',
        'Koi UPI app nahi mili. QR code scan karo.',
        'कोई UPI app नहीं मिला। QR कोड स्कैन करें।',
      );
  String get unableOpenUpiApp => _t(
        'Unable to open UPI app. Scan the QR code instead.',
        'UPI app nahi khuli. QR code scan karo.',
        'UPI app नहीं खुल सका। QR कोड स्कैन करें।',
      );
  String get scanToPay =>
      _t('Scan to pay', 'Scan karke pay karo', 'स्कैन करके भुगतान');
  String planAmountFixed(String plan, String amount) => _t(
        '$plan plan • ₹$amount/- (fixed)',
        '$plan plan • ₹$amount/- (fixed)',
        '$plan plan • ₹$amount/- (fixed)',
      );
  String scanQrUpiPrefilled(String amount) => _t(
        'Scan the QR — your UPI app will open with ₹$amount pre-filled and locked.',
        'QR scan karo — UPI app ₹$amount ke saath khulegi, locked.',
        'QR स्कैन करें — UPI app ₹$amount pre-filled aur locked ke saath khulegi.',
      );
  String get qrNotAvailable =>
      _t('QR not available', 'QR available nahi', 'QR उपलब्ध नहीं');
  String payInUpiApp(String amount) => _t(
        'Pay ₹$amount in UPI app',
        'UPI app mein ₹$amount pay karo',
        'UPI app में ₹$amount pay karo',
      );
  String get upiIdLabel => _t('UPI ID', 'UPI ID', 'UPI ID');
  String get payeeLabel => _t('Payee', 'Payee', 'प्राप्तकर्ता');
  String get amountLabel => _t('Amount', 'Amount', 'राशि');
  String get noteLabel => _t('Note', 'Note', 'नोट');
  String amountLocked(String amount) =>
      _t('₹$amount/- (locked)', '₹$amount/- (locked)', '₹$amount/- (locked)');
  String get enterUtrToVerify => _t(
        'Enter UTR ID to get yourself verified',
        'Verify hone ke liye UTR ID daalo',
        'सत्यापित होने के लिए UTR ID डालें',
      );
  String get copyUtrAfterPayment => _t(
        'After payment, copy the UTR / transaction reference from your UPI app and submit it here.',
        'Payment ke baad UPI app se UTR copy karke yahan submit karo.',
        'भुगतान के बाद UPI app se UTR copy karke yahan submit karo.',
      );
  String get updateUtr => _t('Update UTR', 'UTR update karo', 'UTR अपडेट');
  String get submitUtrForVerification => _t(
        'Submit UTR for verification',
        'Verification ke liye UTR submit karo',
        'सत्यापन के लिए UTR जमा करें',
      );
  String get utrSubmittedWaiting => _t(
        'UTR submitted. Admin will verify your payment and approve the plan.',
        'UTR submit ho gaya. Admin payment verify karke plan approve karega.',
        'UTR जमा। Admin payment verify karke plan approve karega.',
      );
  String get howItWorks =>
      _t('How it works', 'Kaise kaam karta hai', 'यह कैसे काम करता है');
  String get howItWorksSteps => _t(
        '1. Scan the QR or tap "Pay in UPI app" — amount is fixed for this plan.\n'
            '2. Copy the UTR / transaction ID from your UPI app.\n'
            '3. Paste it above and submit for verification.\n'
            '4. Wait for admin approval — your plan activates automatically.',
        '1. QR scan karo ya "Pay in UPI app" tap karo — amount fixed hai.\n'
            '2. UPI app se UTR copy karo.\n'
            '3. Upar paste karke submit karo.\n'
            '4. Admin approval ka wait — plan auto activate hoga.',
        '1. QR scan karo ya "Pay in UPI app" tap karo — amount fixed hai.\n'
            '2. UPI app se UTR copy karo.\n'
            '3. Upar paste karke submit karo.\n'
            '4. Admin approval ka wait — plan auto activate hoga.',
      );
  String get cancelling =>
      _t('Cancelling...', 'Cancel ho raha hai...', 'रद्द हो रहा है...');
  String get cancelRequest =>
      _t('Cancel request', 'Request cancel karo', 'अनुरोध रद्द');
  String get goBack => _t('Go back', 'Wapas jao', 'वापस जाएँ');
  String get completePaymentFirst =>
      _t('Complete payment first', 'Pehle payment complete karo', 'पहले भुगतान पूरा करें');
  String get utrSubmittedActivatePlan => _t(
        'UTR submitted — admin will verify payment and activate your plan',
        'UTR submit — admin payment verify karke plan activate karega',
        'UTR submit — admin payment verify karke plan activate karega',
      );
  String get scanPaySubmitUtr => _t(
        'Scan QR, pay in UPI, then submit UTR to send request to admin',
        'QR scan karo, UPI se pay karo, phir UTR submit karke admin ko request bhejo',
        'QR scan karo, UPI se pay karo, phir UTR submit karke admin ko request bhejo',
      );

  // —— Subscription unlock ——
  String get subscriptionUnlockProgress => _t(
        'Subscription unlock progress',
        'Subscription unlock progress',
        'सदस्यता अनलॉक प्रगति',
      );
  String unitsSoldOfTotal(int sold, int total) => _t(
        '$sold of $total product units sold',
        '$sold of $total product units bik chuke',
        '$sold of $total product units bik chuke',
      );
  String get subscriptionActivateNextUnit => _t(
        'Subscription will activate when the next unit is delivered.',
        'Agla unit deliver hote hi subscription activate hogi.',
        'Agla unit deliver hote hi subscription activate hogi.',
      );
  String get oneMoreUnitSoldAuto => _t(
        '1 more unit sold (in one order or many) and subscription starts automatically.',
        '1 aur unit bikte hi subscription auto start hogi.',
        '1 aur unit bikte hi subscription auto start hogi.',
      );
  String moreUnitsSoldAuto(int remaining) => _t(
        '$remaining more units sold and subscription starts automatically. Payment will be required to stay online.',
        '$remaining aur units bikte hi subscription auto start hogi. Online rehne ke liye payment chahiye hogi.',
        '$remaining aur units bikte hi subscription auto start hogi. Online rehne ke liye payment chahiye hogi.',
      );

  // —— Active plan dialog ——
  String get planStillActive =>
      _t('Plan still active', 'Plan abhi bhi active hai', 'Plan abhi bhi active hai');
  String get planStillActiveBody => _t(
        'Your subscription is still active. You can renew or switch in the last 3 days before it expires.',
        'Subscription abhi active hai. Expire se pehle last 3 days mein renew ya switch kar sakte ho.',
        'Subscription अभी active है। Expire से पहले last 3 days में renew या switch कर सकते हो।',
      );
  String get renewWindowOpenBody => _t(
        'Your plan is ending soon. Renew now so you stay online after expiry — admin will verify your UTR.',
        'Plan jald khatam hoga. Abhi renew karo taaki expiry ke baad offline na ho — admin UTR verify karega.',
        'Plan जल्द खत्म होगा। अभी renew करें ताकि expiry के बाद offline न हों — admin UTR verify करेगा।',
      );
  String get cancelPendingToSwitchPlan => _t(
        'Cancel pending payment to switch plans',
        'Plan switch karne ke liye pending payment cancel karo',
        'Plan switch करने के लिए pending payment cancel करें',
      );
  String get paymentSubmittedWaitingAdmin => _t(
        'Payment submitted — waiting for admin verification.',
        'Payment submit ho gaya — admin verification ka wait hai.',
        'Payment submit हो गया — admin verification का wait है।',
      );
  String get utrLettersNumbersOnly => _t(
        'UTR should contain only letters and numbers (8–40 characters)',
        'UTR mein sirf letters aur numbers (8–40 characters)',
        'UTR में सिर्फ letters और numbers (8–40 characters)',
      );
  String get subscriptionRequestCancelled => _t(
        'Subscription request was cancelled. You can start a new payment.',
        'Subscription request cancel ho gayi. Nayi payment shuru kar sakte ho.',
        'Subscription request cancel हो गई। नई payment शुरू कर सकते हो।',
      );
  String subscriptionRejectedWithReason(String reason) => _t(
        'Payment rejected: $reason',
        'Payment reject hui: $reason',
        'Payment reject हुई: $reason',
      );
  String get copyUpiId => _t('Copy UPI ID', 'UPI ID copy karo', 'UPI ID कॉपी करें');
  String get upiIdCopied =>
      _t('UPI ID copied', 'UPI ID copy ho gayi', 'UPI ID कॉपी हो गई');
  String get waitingAdminVerification => _t(
        'UTR submitted. Waiting for Lane Cart admin to verify payment.',
        'UTR submit ho gaya. Lane Cart admin payment verify karega.',
        'UTR submit हो गया। Lane Cart admin payment verify करेगा।',
      );
  String get expiresOn => _t('Expires on', 'Expire hoga', 'Expire hoga');
  String get timeLeftRepurchase => _t(
        'Time left to repurchase',
        'Dubara kharidne ka time bacha hai',
        'Dubara kharidne ka time bacha hai',
      );
  String get expiresToday =>
      _t('Expires today', 'Aaj expire hoga', 'Aaj expire hoga');

  // —— Why Lane Cart benefits ——
  String get benefitsOfJoining => _t(
        'Benefits of joining Lane Cart Vendors',
        'Lane Cart Vendors join karne ke fayde',
        'लेन कार्ट विक्रेता से जुड़ने के लाभ',
      );
  String get benefitSellOnline =>
      _t('Sell Online Locally', 'Local online becho', 'स्थानीय ऑनलाइन बेचें');
  String get benefitSellOnlineBody => _t(
        'List your shop on Lane Cart and reach customers in Lucknow who prefer buying from trusted local vendors.',
        'Lane Cart pe shop list karo aur Lucknow ke customers tak pahucho jo local vendors se kharidna pasand karte hain.',
        'लेन कार्ट पर दुकान लिस्ट करें और लखनऊ के उन ग्राहकों तक पहुँचें जो विश्वसनीय स्थानीय विक्रेताओं से खरीदना पसंद करते हैं।',
      );
  String get benefitPhotosBody => _t(
        'Stand out with professionally shot and edited product images that help customers choose faster.',
        'Professional product photos se stand out karo — customers jaldi choose karte hain.',
        'प्रोफ़ेशनल उत्पाद फ़ोटो से अलग दिखें — ग्राहक जल्दी चुनते हैं।',
      );
  String get benefitSmartLogistics => _t(
        'Smart Logistics Support',
        'Smart Logistics Support',
        'स्मार्ट लॉजिस्टिक्स सहायता',
      );
  String get benefitAnalytics => _t(
        'Shop Analytics & Growth',
        'Shop Analytics & Growth',
        'दुकान एनालिटिक्स और वृद्धि',
      );
  String get benefitAnalyticsBody => _t(
        'Track sales, orders, and performance insights to understand what sells and grow at your own pace.',
        'Sales, orders aur insights track karo — samjho kya bikta hai aur apni speed se badho.',
        'बिक्री, ऑर्डर और प्रदर्शन ट्रैक करें — समझें क्या बिकता है और अपनी गति से बढ़ें।',
      );
  String get benefitTrustBody => _t(
        'Connect with nearby customers who value local shops, verified listings, and reliable doorstep delivery.',
        'Nearby customers se judo jo local shops, verified listings aur doorstep delivery value karte hain.',
        'पास के ग्राहकों से जुड़ें जो स्थानीय दुकानें, सत्यापित लिस्टिंग और भरोसेमंद डोरस्टेप डिलीवरी महत्व देते हैं।',
      );
  String get benefitFlexiblePricing => _t(
        'Flexible Pricing Plans',
        'Flexible Pricing Plans',
        'लचीले मूल्य प्लान',
      );
  String get benefitFlexiblePricingBody => _t(
        'Choose Basic, Standard, or Gold plans based on your shop size — upgrade anytime as you scale.',
        'Shop size ke hisaab se Basic, Standard ya Gold choose karo — baad mein upgrade kar sakte ho.',
        'दुकान के आकार के अनुसार बेसिक, स्टैंडर्ड या गोल्ड चुनें — बढ़ने पर कभी भी अपग्रेड करें।',
      );
}
