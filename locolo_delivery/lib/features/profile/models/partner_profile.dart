class PersonalDetails {
  const PersonalDetails({
    required this.fullName,
    required this.phone,
    required this.email,
    required this.city,
    required this.aadhaar,
    required this.pan,
  });

  final String fullName;
  final String phone;
  final String email;
  final String city;
  final String aadhaar;
  final String pan;

  static const defaults = PersonalDetails(
    fullName: '',
    phone: '',
    email: '',
    city: 'Lucknow',
    aadhaar: '',
    pan: '',
  );

  PersonalDetails copyWith({
    String? fullName,
    String? phone,
    String? email,
    String? city,
    String? aadhaar,
    String? pan,
  }) {
    return PersonalDetails(
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      city: city ?? this.city,
      aadhaar: aadhaar ?? this.aadhaar,
      pan: pan ?? this.pan,
    );
  }

  Map<String, String> toMap() => {
        'fullName': fullName,
        'phone': phone,
        'email': email,
        'city': city,
        'aadhaar': aadhaar,
        'pan': pan,
      };

  factory PersonalDetails.fromMap(Map<String, String> map) {
    return PersonalDetails(
      fullName: map['fullName'] ?? defaults.fullName,
      phone: map['phone'] ?? defaults.phone,
      email: map['email'] ?? defaults.email,
      city: map['city'] ?? defaults.city,
      aadhaar: map['aadhaar'] ?? defaults.aadhaar,
      pan: map['pan'] ?? defaults.pan,
    );
  }
}

class VehicleDetails {
  const VehicleDetails({
    required this.type,
    required this.number,
    required this.model,
    required this.color,
    required this.licence,
    this.rcStatus = 'Pending',
    this.insurance = 'Active',
  });

  final String type;
  final String number;
  final String model;
  final String color;
  final String licence;
  final String rcStatus;
  final String insurance;

  static const defaults = VehicleDetails(
    type: 'Bike',
    number: '',
    model: '',
    color: '',
    licence: '',
    rcStatus: 'Pending',
    insurance: 'Active',
  );

  String get summary => '$type · $number';

  VehicleDetails copyWith({
    String? type,
    String? number,
    String? model,
    String? color,
    String? licence,
    String? rcStatus,
    String? insurance,
  }) {
    return VehicleDetails(
      type: type ?? this.type,
      number: number ?? this.number,
      model: model ?? this.model,
      color: color ?? this.color,
      licence: licence ?? this.licence,
      rcStatus: rcStatus ?? this.rcStatus,
      insurance: insurance ?? this.insurance,
    );
  }

  Map<String, String> toMap() => {
        'type': type,
        'number': number,
        'model': model,
        'color': color,
        'licence': licence,
        'rcStatus': rcStatus,
        'insurance': insurance,
      };

  factory VehicleDetails.fromMap(Map<String, String> map) {
    return VehicleDetails(
      type: map['type'] ?? defaults.type,
      number: map['number'] ?? defaults.number,
      model: map['model'] ?? defaults.model,
      color: map['color'] ?? defaults.color,
      licence: map['licence'] ?? defaults.licence,
      rcStatus: map['rcStatus'] ?? defaults.rcStatus,
      insurance: map['insurance'] ?? defaults.insurance,
    );
  }
}

class BankDetails {
  const BankDetails({
    required this.accountHolder,
    required this.bankName,
    required this.accountNumber,
    required this.ifsc,
    required this.upiId,
    required this.payoutMode,
    this.upiQrImageUrl = '',
  });

  final String accountHolder;
  final String bankName;
  final String accountNumber;
  final String ifsc;
  final String upiId;
  final String payoutMode;
  final String upiQrImageUrl;

  static const defaults = BankDetails(
    accountHolder: '',
    bankName: '',
    accountNumber: '',
    ifsc: '',
    upiId: '',
    payoutMode: 'Daily settlement',
    upiQrImageUrl: '',
  );

  BankDetails copyWith({
    String? accountHolder,
    String? bankName,
    String? accountNumber,
    String? ifsc,
    String? upiId,
    String? payoutMode,
    String? upiQrImageUrl,
  }) {
    return BankDetails(
      accountHolder: accountHolder ?? this.accountHolder,
      bankName: bankName ?? this.bankName,
      accountNumber: accountNumber ?? this.accountNumber,
      ifsc: ifsc ?? this.ifsc,
      upiId: upiId ?? this.upiId,
      payoutMode: payoutMode ?? this.payoutMode,
      upiQrImageUrl: upiQrImageUrl ?? this.upiQrImageUrl,
    );
  }

  Map<String, String> toMap() => {
        'accountHolder': accountHolder,
        'bankName': bankName,
        'accountNumber': accountNumber,
        'ifsc': ifsc,
        'upiId': upiId,
        'payoutMode': payoutMode,
        'upiQrImageUrl': upiQrImageUrl,
      };

  factory BankDetails.fromMap(Map<String, String> map) {
    return BankDetails(
      accountHolder: map['accountHolder'] ?? defaults.accountHolder,
      bankName: map['bankName'] ?? defaults.bankName,
      accountNumber: map['accountNumber'] ?? defaults.accountNumber,
      ifsc: map['ifsc'] ?? defaults.ifsc,
      upiId: map['upiId'] ?? defaults.upiId,
      payoutMode: map['payoutMode'] ?? defaults.payoutMode,
      upiQrImageUrl: map['upiQrImageUrl'] ?? defaults.upiQrImageUrl,
    );
  }
}
