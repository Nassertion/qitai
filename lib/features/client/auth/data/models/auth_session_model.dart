
import 'package:qitai/features/client/auth/domain/entities/auth_session.dart';
import 'package:qitai/features/client/user/account/data/models/user_model.dart';

class AuthSessionModel {
  final String accessToken;
  final UserModel user;
  final bool? profileComplete;
  final bool? phoneVerified;

  const AuthSessionModel({
    required this.accessToken,
    required this.user,
    this.profileComplete,
    this.phoneVerified,
  });

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    return AuthSessionModel(
      accessToken: json['token'] as String,
      user: UserModel.fromJson(
        json['user'] as Map<String, dynamic>,
      ),
      profileComplete: json['profile_complete'] as bool?,
      phoneVerified: json['phone_verified'] as bool?,
    );
  }

  AuthSession toEntity() {
    return AuthSession(
      accessToken: accessToken,
      user: user.toEntity(),
    );
  }
}
