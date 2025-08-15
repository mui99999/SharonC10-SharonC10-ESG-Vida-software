import 'package:ESGVida/model/user.dart';
import 'package:ESGVida/pkg/cache/core.dart';
import 'package:ESGVida/pkg/constants/cache.dart';
import 'package:ESGVida/pkg/constants/common.dart';
import 'package:ESGVida/pkg/constants/sp.dart';
import 'package:ESGVida/pkg/utils/common.dart';
import 'package:ESGVida/pkg/utils/jwt.dart';
import 'package:ESGVida/pkg/utils/location.dart';
import 'package:ESGVida/pkg/utils/sp.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';

class GlobalInMemoryData {
  static final GlobalInMemoryData I = GlobalInMemoryData();
  LoginUserModel? loginUser;
  String? token;
  bool get isLogin =>
      token != null && loginUser != null && !isTokenExpired(token!);
  // late String locale;
  String? locale;
  final String deviceType = GetPlatform.isAndroid
      ? "Android"
      : GetPlatform.isIOS
          ? "IOS"
          : "";
  String get deviceToken => _deviceToken ?? CommonConstant.DEFAULT_DEVICE_TOKEN;
  String? _deviceToken;

  int? get userId => loginUser?.profile?.id;
  bool isLoginUser(int? userId) => this.userId != null && this.userId == userId;

  Future<void> init() async {
    // Retrieve the token from storage
    final String? retrievedTokenFromStorage = await SP.get<String>(SPConstant.TOKEN); // Renamed for clarity

    // ----- VVVV DEBUGGING PRINT STATEMENT ADDED HERE VVVV -----
    print('----------------------------------------------------');
    print('DEBUG: Token retrieved in GlobalInMemoryData.init:');
    print("'$retrievedTokenFromStorage'"); // Print the raw token from storage
    print('----------------------------------------------------');
    // ----- ^^^^ DEBUGGING PRINT STATEMENT ADDED HERE ^^^^ -----

    // Use the retrieved token for the check
    if (retrievedTokenFromStorage != null &&
        retrievedTokenFromStorage.isNotEmpty && // Good practice to check for empty string too
        !isTokenExpired(retrievedTokenFromStorage)) { // Pass the retrieved token here
      this.token = retrievedTokenFromStorage; // Assign to class member if valid and not expired
      loginUser = await SP.get(SPConstant.LOGIN_USER,
          converter: LoginUserModel.fromJson);
      print("DEBUG: Token is valid and not expired. User data loaded."); // Added for more info
    } else {
      // Added for more info on why the token wasn't set
      if (retrievedTokenFromStorage == null || retrievedTokenFromStorage.isEmpty) {
        print("DEBUG: No token found in storage or token is empty in GlobalInMemoryData.init.");
      } else {
        // This means isTokenExpired(retrievedTokenFromStorage) returned true
        print("DEBUG: Token found but isTokenExpired returned true (token might be expired or malformed).");
      }
      this.token = null; // Ensure class member token is null if not valid
      this.loginUser = null; // Ensure loginUser is null if token is not valid
    }

    var localeFromStorage = await SP.get<String>(SPConstant.LOCALE); // Renamed for clarity
    if (localeFromStorage == null) {
      final systemDefault = LocaleUtils.toDash(Get.deviceLocale);
      localeFromStorage = CommonConstant.LOCALES.containsKey(systemDefault)
          ? systemDefault
          : CommonConstant.DEFAULT_LOCALE;
    }
    // localeFromStorage = localeFromStorage!; // This line can cause an error if localeFromStorage is still null
    this.locale = localeFromStorage; // Assign directly, it's nullable

    _deviceToken = await SP.get<String>(SPConstant.DEVICE_TOKEN);
    print("DEBUG: GlobalInMemoryData.init complete. Current class token: '${this.token}'"); // Final check
  }


  Future<void> setGEO(double longitude, double latitude, String address) async {
    LazyCacheManager.instance.saveCache(
      CacheConstant.GEO,
      (longitude, latitude, address),
      const Duration(minutes: 2),
    );
  }

  Future<(double longitude, double latitude, String address)> getGEO() async {
    var data = await LazyCacheManager.instance.getCacheEventExpired<
        (double longitude, double latitude, String address)>(
      CacheConstant.GEO,
    );
    if (data == null || data.isExpired()) {
      bool isOK = await loadLocationIfHasNotLoad();
      if (!isOK) {
        await LazyCacheManager.instance.saveCache(
          CacheConstant.GEO,
          (0.0, 0.0, ""),
          const Duration(
            minutes: 10,
          ),
        );
      }
      data = await LazyCacheManager.instance.getCacheEventExpired<
          (double longitude, double latitude, String address)>(
        CacheConstant.GEO,
      );
    }
    if (data == null) {
      return (0.0, 0.0, "");
    }
    return data.value;
  }

  Future<void> obtainDeviceToken() async {
    if (_deviceToken == null) {
      await FirebaseMessaging.instance.getToken().then((value) {
        if (value != null) {
          setDeviceToken(value);
        } else {
          print("[esdvida.firebase] obtain  device token");
        }
      }).onError((error, stackTrace) {
        print(
            "[esdvida.firebase] has error when obtain empty device token, $error\n\t$stackTrace");
      });
    }
  }

  Future<void> setDeviceToken(String? deviceToken) async {
    if (deviceToken != null) {
      await SP.set<String>(SPConstant.DEVICE_TOKEN, deviceToken);
      _deviceToken = deviceToken;
    }
  }

  Future<void> setLocale(String locale) async {
    await SP.set<String>(SPConstant.LOCALE, locale);
    this.locale = locale;
  }

  Future<void> setToken(String tokenToSet) async { // Renamed parameter for clarity
    print("DEBUG: setToken called with: '$tokenToSet'"); // Print token being saved
    await SP.set<String>(SPConstant.TOKEN, tokenToSet);
    this.token = tokenToSet; // Update class member
  }

  Future<void> setLoginUser(LoginUserModel loginUser) async {
    await SP.set(SPConstant.LOGIN_USER, loginUser,
        converter: (data) => data.toJson());
    this.loginUser = loginUser;
  }

  Future<void> clearLoginData() async {
    print("DEBUG: clearLoginData called.");
    await SP.remove(SPConstant.LOGIN_USER);
    await SP.remove(SPConstant.TOKEN);
    this.loginUser = null; // Clear class member
    this.token = null;     // Clear class member
  }
}
