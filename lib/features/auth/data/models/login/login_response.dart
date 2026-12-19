import 'package:json_annotation/json_annotation.dart';
import 'package:tracking_app/features/auth/domain/entities/login/login_entity.dart';

part 'login_response.g.dart';

@JsonSerializable()
class LoginResponse {
  @JsonKey(name: 'status')
  final bool status;

  @JsonKey(name: 'code')
  final int code;

  final String message;

  @JsonKey(fromJson: loginDataFromJson)
  final LoginData? data;

  const LoginResponse({
    required this.status,
    required this.code,
    required this.message,
    required this.data,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) =>
      _$LoginResponseFromJson(json);

  Map<String, dynamic> toJson() => _$LoginResponseToJson(this);
}

@JsonSerializable()
class LoginData {
  @JsonKey(fromJson: loginUserFromJson)
  final LoginUser? user;

  @JsonKey(name: 'token')
  final String accessToken;

  final String refreshToken;

  @JsonKey(defaultValue: '')
  final String accessTokenExpiresAt;

  const LoginData({
    this.user,
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresAt,
  });

  LoginEntity toDomain() {
    return LoginEntity(
      accessToken: accessToken,
      refreshToken: refreshToken,
      role: user?.roles.isNotEmpty == true ? user!.roles.first : '',
    );
  }

  factory LoginData.fromJson(Map<String, dynamic> json) =>
      _$LoginDataFromJson(json);

  Map<String, dynamic> toJson() => _$LoginDataToJson(this);
}

@JsonSerializable()
class LoginUser {
  @JsonKey(defaultValue: '')
  final String id;

  @JsonKey(defaultValue: '')
  final String email;

  @JsonKey(defaultValue: <String>[])
  final List<String> roles;

  @JsonKey(name: 'name', defaultValue: '')
  final String name;

  const LoginUser({
    required this.id,
    required this.email,
    required this.roles,
    this.name = '',
  });

  factory LoginUser.fromJson(Map<String, dynamic> json) =>
      _$LoginUserFromJson(json);

  Map<String, dynamic> toJson() => _$LoginUserToJson(this);
}

/// Parses the login `data` payload defensively: a missing, malformed or
/// token-less payload means there is no session to restore.
LoginData? loginDataFromJson(dynamic raw) {
  try {
    final Map<String, dynamic> map;

    if (raw is Map<String, dynamic>) {
      map = raw;
    } else if (raw is Map) {
      map = Map<String, dynamic>.from(raw);
    } else if (raw is List && raw.isNotEmpty && raw.first is Map) {
      map = Map<String, dynamic>.from(raw.first as Map);
    } else {
      return null;
    }

    final data = LoginData.fromJson(map);
    if (data.accessToken.isEmpty || data.refreshToken.isEmpty) return null;
    return data;
  } catch (_) {
    return null;
  }
}

LoginUser? loginUserFromJson(dynamic raw) {
  try {
    if (raw is Map<String, dynamic>) {
      return LoginUser.fromJson(raw);
    }

    if (raw is Map) {
      return LoginUser.fromJson(Map<String, dynamic>.from(raw));
    }

    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return LoginUser.fromJson(Map<String, dynamic>.from(raw.first as Map));
    }
  } catch (_) {
    return null;
  }

  return null;
}
