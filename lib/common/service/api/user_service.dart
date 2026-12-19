import 'package:image_picker/image_picker.dart';
import 'package:krimson/common/controller/base_controller.dart';
import 'package:krimson/common/controller/firebase_firestore_controller.dart';
import 'package:krimson/common/manager/logger.dart';
import 'package:krimson/common/manager/session_manager.dart';
import 'package:krimson/common/service/api/api_service.dart';
import 'package:krimson/common/service/utils/params.dart';
import 'package:krimson/common/service/utils/web_service.dart';
import 'package:krimson/model/general/status_model.dart';
import 'package:krimson/model/user_model/block_user_model.dart';
import 'package:krimson/model/user_model/follower_model.dart';
import 'package:krimson/model/user_model/following_model.dart';
import 'package:krimson/model/user_model/links_model.dart';
import 'package:krimson/model/user_model/user_model.dart';
import 'package:krimson/model/user_model/users_model.dart';
import 'package:krimson/model/referral/streamer_referral.dart';
import 'package:krimson/screen/edit_profile_screen/widget/add_edit_link_sheet.dart';
import 'package:krimson/utilities/app_platform.dart';
import 'package:krimson/utilities/app_res.dart';

enum LoginMethod {
  email,
  google,
  apple,
  anonymous;

  String title() {
    switch (this) {
      case LoginMethod.email:
        return 'email';
      case LoginMethod.google:
        return 'google';
      case LoginMethod.apple:
        return 'apple';
      case LoginMethod.anonymous:
        return 'guest';
    }
  }
}

class UserService {
  UserService._();

  static final UserService instance = UserService._();

  Future<User?> logInUser({
    String? fullName,
    required String identity,
    String? deviceToken,
    required LoginMethod loginMethod,
    bool keepAuthToken = false,
    String? referralCode,
  }) async {
    UserModel model = await ApiService.instance.call(
        url: WebService.user.loginInUser,
        cancelAuthToken: !keepAuthToken,
        param: {
          Params.fullname: fullName,
          Params.identity: identity,
          Params.deviceToken: deviceToken,
          Params.device: AppPlatform.isAndroid ? 0 : 1,
          Params.loginMethod: loginMethod.title(),
          if (referralCode != null && referralCode.isNotEmpty)
            Params.referralCode: referralCode,
        },
        fromJson: UserModel.fromJson);

    if (model.status == true && model.data != null) {
      SessionManager.instance.setUser(model.data);
      SessionManager.instance.setAuthToken(model.data?.token);
      SessionManager.instance.setLogin(true);
      return model.data;
    }
    BaseController.share.showSnackBar(model.message ?? 'Login failed');
    return null;
  }

  Future<User?> logInFakeUser({
    required String identity,
    required String? password,
    String? fullName,
    String? deviceToken,
    required LoginMethod loginMethod,
    bool keepAuthToken = false,
  }) async {
    UserModel model = await ApiService.instance.call(
        url: WebService.user.logInFakeUser,
        cancelAuthToken: !keepAuthToken,
        param: {
          Params.identity: identity,
          Params.password: password,
          Params.fullname: fullName,
          Params.deviceToken: deviceToken,
          Params.device: AppPlatform.isAndroid ? 0 : 1,
          Params.loginMethod: loginMethod.title()
        },
        fromJson: UserModel.fromJson);

    if (model.status == true && model.data != null) {
      SessionManager.instance.setUser(model.data);
      SessionManager.instance.setAuthToken(model.data?.token);
      SessionManager.instance.setLogin(true);
      return model.data;
    }
    // El snackbar lo muestra el caller tras cerrar el loader (evita Get.back
    // del dialog que oculta/cancela el mensaje).
    return null;
  }

  Future<User?> registerUser({
    required String identity,
    required String password,
    required String fullName,
    String? deviceToken,
    required LoginMethod loginMethod,
    String? dob,
    String? country,
    String? countryCode,
    String? appLanguage,
    String? appRole,
    String? agencyCode,
    String? referralCode,
    bool keepAuthToken = false,
  }) async {
    UserModel model = await ApiService.instance.call(
        url: WebService.user.registerUser,
        cancelAuthToken: !keepAuthToken,
        param: {
          Params.identity: identity,
          Params.password: password,
          Params.fullname: fullName,
          Params.deviceToken: deviceToken,
          Params.device: AppPlatform.isAndroid ? 0 : 1,
          Params.loginMethod: loginMethod.title(),
          if (dob != null && dob.isNotEmpty) Params.dob: dob,
          if (country != null && country.isNotEmpty) Params.country: country,
          if (countryCode != null && countryCode.isNotEmpty)
            Params.countryCode: countryCode,
          if (appLanguage != null && appLanguage.isNotEmpty)
            Params.appLanguage: appLanguage,
          if (appRole != null && appRole.isNotEmpty) Params.appRole: appRole,
          if (agencyCode != null && agencyCode.isNotEmpty)
            Params.agencyCode: agencyCode,
          if (referralCode != null && referralCode.isNotEmpty)
            Params.referralCode: referralCode,
        },
        fromJson: UserModel.fromJson);

    if (model.status == true && model.data != null) {
      SessionManager.instance.setUser(model.data);
      SessionManager.instance.setAuthToken(model.data?.token);
      SessionManager.instance.setPassword(password);
      SessionManager.instance.setLogin(true);
      return model.data;
    }
    BaseController.share.showSnackBar(
        model.message ?? 'Registration failed');
    return null;
  }

  Future<User?> logInAnonymousUser({
    String? deviceToken,
    String? appLanguage,
    String? fullName,
    int? avatar,
    bool resume = false,
  }) async {
    await SessionManager.instance.ensureDeviceUuid();
    UserModel model = await ApiService.instance.call(
        url: WebService.user.logInAnonymousUser,
        cancelAuthToken: true,
        param: {
          Params.deviceToken: deviceToken,
          Params.device: AppPlatform.isAndroid ? 0 : 1,
          ...SessionManager.instance.deviceUuidParams(),
          Params.loginMethod: LoginMethod.anonymous.title(),
          if (resume) Params.resume: 1,
          if (appLanguage != null && appLanguage.isNotEmpty)
            Params.appLanguage: appLanguage,
          if (fullName != null && fullName.trim().isNotEmpty)
            Params.fullname: fullName.trim(),
          if (avatar != null && avatar >= 1 && avatar <= 5) Params.avatar: avatar,
        },
        fromJson: UserModel.fromJson);

    if (model.status == true && model.data != null) {
      SessionManager.instance.setUser(model.data);
      SessionManager.instance.setAuthToken(model.data?.token);
      SessionManager.instance.setLogin(true);
      return model.data;
    }
    if (resume) {
      return null;
    }
    BaseController.share.showSnackBar(
        model.message ?? 'No se pudo entrar como invitado');
    return null;
  }

  /// Perfil Guest ligado a este dispositivo, sin iniciar sesión.
  Future<LastGuest?> peekAnonymousUser() async {
    await SessionManager.instance.ensureDeviceUuid();
    try {
      final response = await ApiService.instance.call<Map<String, dynamic>>(
        url: WebService.user.peekAnonymousUser,
        cancelAuthToken: true,
        param: SessionManager.instance.deviceUuidParams(),
      );
      if (response['status'] != true) return null;
      final data = response['data'];
      if (data is! Map) return null;
      final guest = LastGuest.fromJson(Map<String, dynamic>.from(data));
      if (guest.id <= 0) return null;
      return guest;
    } catch (_) {
      return null;
    }
  }

  Future<StatusModel> deleteMyAccount() async {
    StatusModel response = await ApiService.instance.call(
        url: WebService.user.deleteMyAccount, fromJson: StatusModel.fromJson);
    return response;
  }

  Future<StatusModel> logoutUser() async {
    await SessionManager.instance.ensureDeviceUuid();
    StatusModel response = await ApiService.instance.call(
        url: WebService.user.logOutUser,
        param: SessionManager.instance.deviceUuidParams(),
        fromJson: StatusModel.fromJson);
    return response;
  }

  Future<User?> subscribePlus() async {
    UserModel userModel = await ApiService.instance.call(
      url: WebService.user.subscribePlus,
      fromJson: UserModel.fromJson,
    );
    if (userModel.status == true && userModel.data != null) {
      SessionManager.instance.setUser(userModel.data);
      return userModel.data;
    }
    throw Exception(userModel.message ?? 'PLUS+ subscription failed');
  }

  /// Starts a Didit KYC session. Returns session payload:
  /// `{session_id, session_token, url, status, kyc_status}` or user if already approved.
  Future<Map<String, dynamic>> startKyc({String? callback, String? language}) async {
    final response = await ApiService.instance.call<Map<String, dynamic>>(
      url: WebService.user.startKyc,
      param: {
        if (callback != null && callback.isNotEmpty) 'callback': callback,
        if (language != null && language.isNotEmpty) 'language': language,
      },
    );
    if (response['status'] != true) {
      throw Exception(response['message']?.toString() ?? 'KYC session failed');
    }
    final data = response['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return response;
  }

  /// Pregunta a Didit el resultado de la sesión y actualiza kyc_status.
  Future<Map<String, dynamic>> syncKyc() async {
    final response = await ApiService.instance.call<Map<String, dynamic>>(
      url: WebService.user.syncKyc,
    );
    if (response['status'] != true) {
      throw Exception(response['message']?.toString() ?? 'KYC status check failed');
    }
    final data = response['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return response;
  }

  Future<User?> fetchUserDetails({int? userId, Function()? onError}) async {
    UserModel userModel = await ApiService.instance.call(
        url: WebService.user.fetchUserDetails,
        param: {
          Params.userId: userId ?? SessionManager.instance.getUserID(),
          ...SessionManager.instance.deviceUuidParams(),
        },
        fromJson: UserModel.fromJson,
        onError: onError);
    if (userModel.status == true &&
        userId == SessionManager.instance.getUserID()) {
      SessionManager.instance.setUser(userModel.data);
    }
    return userModel.data;
  }

  Future<User?> updateUserDetails(
      {XFile? profilePhoto,
      String? fullname,
      String? userName,
      String? bio,
      String? email,
      String? phoneNumber,
      int? mobileCountryCode,
      String? countryCode,
      String? country,
      String? appLanguage,
      bool? showMyFollowing,
      bool? receiveMessage,
      bool? matchEnabled,
      bool? notifyPostLike,
      bool? notifyPostComment,
      bool? notifyFollow,
      bool? notifyMention,
      bool? notifyGiftReceived,
      bool? notifyChat,
      List<int>? savedMusicIds,
      double? lat,
      double? lon,
      String? whoCanSeePost,
      String? appLastUsed,
      String? region,
      String? regionName,
      String? timezone,
      int? isVerify,
      Function(double percentage)? onProgress}) async {
    UserModel userModel = await ApiService.instance.multiPartCallApi(
        url: WebService.user.updateUserDetails,
        onProgress: onProgress,
        filesMap: {
          Params.profilePhoto: [profilePhoto]
        },
        param: {
          Params.fullname: fullname,
          Params.username: userName,
          Params.bio: bio,
          Params.userEmail: email,
          Params.userMobileNo: phoneNumber,
          Params.country: country,
          Params.countryCode: countryCode,
          Params.whoCanViewPost: whoCanSeePost,
          Params.mobileCountryCode: mobileCountryCode,
          if (isVerify != null) Params.isVerify: isVerify,
          if (receiveMessage != null)
            Params.receiveMessage: receiveMessage ? 1 : 0,
          if (matchEnabled != null)
            Params.matchEnabled: matchEnabled ? 1 : 0,
          if (showMyFollowing != null)
            Params.showMyFollowing: showMyFollowing ? 1 : 0,
          if (notifyPostLike != null)
            Params.notifyPostLike: notifyPostLike ? 1 : 0,
          if (notifyPostComment != null)
            Params.notifyPostComment: notifyPostComment ? 1 : 0,
          if (notifyFollow != null) Params.notifyFollow: notifyFollow ? 1 : 0,
          if (notifyMention != null)
            Params.notifyMention: notifyMention ? 1 : 0,
          if (notifyGiftReceived != null)
            Params.notifyGiftReceived: notifyGiftReceived ? 1 : 0,
          if (notifyChat != null) Params.notifyChat: notifyChat ? 1 : 0,
          if (savedMusicIds != null)
            Params.savedMusicIds: savedMusicIds.join(','),
          if (appLanguage != null) Params.appLanguage: appLanguage,
          if (lat != null) Params.lat: lat,
          if (lon != null) Params.lon: lon,
          if (appLastUsed != null) Params.appLastUsedAt: appLastUsed,
          if (region != null) Params.region: region,
          if (regionName != null) Params.regionName: regionName,
          if (timezone != null) Params.timezone: timezone
        },
        fromJson: UserModel.fromJson);
    if (userModel.status == true) {
      SessionManager.instance.setUser(userModel.data);
      FirebaseFirestoreController.instance.updateUser(userModel.data);
    }
    return userModel.data;
  }

  Future<StatusModel> checkUsernameAvailability(
      {required String userName}) async {
    return await ApiService.instance.call(
        url: WebService.user.checkUsernameAvailability,
        param: {Params.username: userName},
        fromJson: StatusModel.fromJson);
  }

  Future<LinksModel> addEditDeleteUserLink(
      {String? title,
      String? urlLink,
      int? linkId,
      required LinkType linkType}) async {
    String url;

    switch (linkType) {
      case LinkType.add:
        url = WebService.user.addUserLink;
      case LinkType.edit:
        url = WebService.user.editeUserLink;
      case LinkType.delete:
        url = WebService.user.deleteUserLink;
    }

    LinksModel model = await ApiService.instance.call(
        url: url,
        fromJson: LinksModel.fromJson,
        param: {
          Params.linkId: linkId,
          Params.title: title,
          Params.url: urlLink
        });
    return model;
  }

  Future<List<User>> searchUsers(
      {int? lastItemId,
      String keyWord = '',
      String? appRole,
      required int limit}) async {
    UsersModel model = await ApiService.instance.call(
        url: WebService.user.searchUsers,
        param: {
          if (lastItemId != null) Params.lastItemId: lastItemId,
          Params.limit: limit,
          if (keyWord.isNotEmpty) Params.keyword: keyWord,
          if ((appRole ?? '').trim().isNotEmpty) Params.appRole: appRole!.trim(),
        },
        fromJson: UsersModel.fromJson);
    return model.data ?? [];
  }

  /// Explorar: solo streamers, filtros país / idioma / keyword / presencia.
  Future<List<User>> exploreStreamers({
    int? lastItemId,
    int? offset,
    String keyWord = '',
    String? country,
    String? countryCode,
    String? appLanguage,
    String presence = 'all',
    required int limit,
  }) async {
    UsersModel model = await ApiService.instance.call(
        url: WebService.user.exploreStreamers,
        param: {
          if (offset != null) Params.offset: offset,
          if (offset == null && lastItemId != null)
            Params.lastItemId: lastItemId,
          Params.limit: limit,
          if (keyWord.isNotEmpty) Params.keyword: keyWord,
          if ((country ?? '').trim().isNotEmpty) Params.country: country,
          if ((countryCode ?? '').trim().isNotEmpty)
            Params.countryCode: countryCode,
          if ((appLanguage ?? '').trim().isNotEmpty)
            Params.appLanguage: appLanguage,
          if (presence.trim().isNotEmpty) Params.presence: presence.trim(),
        },
        fromJson: UsersModel.fromJson);
    return model.data ?? [];
  }

  Future<List<Follower>> fetchMyFollowers(
      {required int lastItemId, required int? userId}) async {
    bool isMe = userId == SessionManager.instance.getUserID();
    String url = isMe
        ? WebService.user.fetchMyFollowers
        : WebService.user.fetchUserFollowers;

    FollowerModel model = await ApiService.instance.call(
        url: url,
        param: {
          Params.limit: AppRes.paginationLimit,
          if (lastItemId != -1) Params.lastItemId: lastItemId,
          if (!isMe) Params.userId: userId,
        },
        fromJson: FollowerModel.fromJson);
    return model.data ?? [];
  }

  Future<List<Following>> fetchMyFollowing(
      {required int lastItemId, required int? userId}) async {
    bool isMe = userId == SessionManager.instance.getUserID();
    String url = isMe
        ? WebService.user.fetchMyFollowings
        : WebService.user.fetchUserFollowings;

    FollowingModel model = await ApiService.instance.call(
        url: url,
        param: {
          Params.limit: AppRes.paginationLimit,
          if (lastItemId != -1) Params.lastItemId: lastItemId,
          if (!isMe) Params.userId: userId,
        },
        fromJson: FollowingModel.fromJson);
    return model.data ?? [];
  }

  Future<StatusModel> followUser({required int userId}) async {
    StatusModel model = await ApiService.instance.call(
      url: WebService.user.followUser,
      param: {Params.userId: userId},
      fromJson: StatusModel.fromJson,
    );
    return model;
  }

  Future<StatusModel> unFollowUser({required int userId}) async {
    StatusModel model = await ApiService.instance.call(
      url: WebService.user.unFollowUser,
      param: {Params.userId: userId},
      fromJson: StatusModel.fromJson,
    );
    return model;
  }

  Future<StatusModel> unBlockUser({required int userId}) async {
    StatusModel model = await ApiService.instance.call(
        url: WebService.user.unBlockUser,
        param: {Params.userId: userId},
        fromJson: StatusModel.fromJson);

    return model;
  }

  Future<StatusModel> blockUser({required int userId}) async {
    StatusModel model = await ApiService.instance.call(
        url: WebService.user.blockUser,
        param: {Params.userId: userId},
        fromJson: StatusModel.fromJson);
    return model;
  }

  Future<StatusModel> reportPost(
      {required int userId,
      required String reason,
      required String description}) async {
    StatusModel model = await ApiService.instance.call(
        url: WebService.user.reportUser,
        param: {
          Params.userId: userId,
          Params.reason: reason,
          Params.description: description,
        },
        fromJson: StatusModel.fromJson);
    return model;
  }

  Future<List<BlockUsers>> fetchMyBlockedUsers() async {
    BlockUserModel response = await ApiService.instance.call(
      url: WebService.user.fetchMyBlockedUsers,
      fromJson: BlockUserModel.fromJson,
    );
    return response.data ?? [];
  }

  Future<void> reportPush(Map<String, String> fields) async {
    if (!SessionManager.instance.hasAuthToken) return;
    try {
      await ApiService.instance.call<Map<String, dynamic>>(
        url: WebService.user.pushDiagnostics,
        param: fields,
      );
    } catch (e) {
      Loggers.error('pushDiagnostics: ${e.runtimeType}');
    }
  }

  Future<bool> syncDeviceToken(String token) async {
    final value = token.trim();
    if (value.length < 80 || value.toLowerCase().startsWith('krimson')) {
      return false;
    }
    if (!SessionManager.instance.isLogin() ||
        !SessionManager.instance.hasAuthToken) {
      return false;
    }
    try {
      final response = await ApiService.instance.call<Map<String, dynamic>>(
        url: WebService.user.updateUserDetails,
        param: {Params.deviceToken: value},
      );
      return _isOk(response['status']);
    } catch (e) {
      Loggers.error('syncDeviceToken: $e');
      return false;
    }
  }

  Future<void> updateLastUsedAt({bool? inForeground, void Function()? onMissingPushToken}) async {
    if (!SessionManager.instance.isLogin() ||
        !SessionManager.instance.hasAuthToken) {
      return;
    }
    try {
      final session = SessionManager.instance.getAuthToken();
      final response = await ApiService.instance.call<Map<String, dynamic>>(
        url: WebService.user.updateLastUsedAt,
        param: inForeground == null
            ? null
            : {'app_in_foreground': inForeground ? '1' : '0'},
      );
      if (session != SessionManager.instance.getAuthToken() ||
          !_isOk(response['status'])) {
        return;
      }
      final data = response['data'];
      if (inForeground == true && data is Map &&
          data['push_token_registered'] == false) {
        onMissingPushToken?.call();
      }
      final user = SessionManager.instance.getUser();
      if (user != null) {
        user.isActive = 1;
        user.appLastUsedAt = DateTime.now().toIso8601String();
        SessionManager.instance.setUser(user);
      }
    } catch (_) {
      // No bloquear la UI si falla el heartbeat.
    }
  }

  bool _isOk(dynamic status) => status == true || status == 1 || '$status' == 'true';

  Future<List<ImpressionQuality>> fetchImpressionCatalog({
    required int streamerId,
  }) async {
    try {
      final res = await ApiService.instance.call<Map<String, dynamic>>(
        url: WebService.user.impressionCatalog,
        param: {
          Params.streamerId: streamerId,
          Params.appLanguage: SessionManager.instance.getLang(),
        },
      );
      if (!_isOk(res['status'])) return const [];
      final data = res['data'];
      if (data is! Map) return const [];
      return ImpressionQuality.listFrom(data['traits']);
    } catch (_) {
      return const [];
    }
  }

  Future<User?> rateImpression({
    required int streamerId,
    required List<int> traitIds,
  }) async {
    try {
      final res = await ApiService.instance.call<Map<String, dynamic>>(
        url: WebService.user.impressionRate,
        param: {
          Params.streamerId: streamerId,
          Params.traitIds: traitIds.join(','),
          Params.appLanguage: SessionManager.instance.getLang(),
        },
      );
      if (!_isOk(res['status'])) {
        BaseController.share.showSnackBar(res['message']?.toString() ?? 'Error');
        return null;
      }
      return fetchUserDetails(userId: streamerId);
    } catch (e) {
      BaseController.share.showSnackBar(e.toString());
      return null;
    }
  }

  Future<StreamerReferral> fetchMyReferral() async {
    final json = await ApiService.instance.call<Map<String, dynamic>>(
      url: WebService.user.fetchMyReferral,
      param: const {},
      fromJson: (j) => j,
    );
    if (json['status'] != true) {
      throw Exception(json['message'] ?? 'No se pudo cargar el referido');
    }
    return StreamerReferral.fromJson(json);
  }
}
