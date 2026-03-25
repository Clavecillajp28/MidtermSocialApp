// ─────────────────────────────────────────────────────────────
// lib/models/user_model.dart
// ─────────────────────────────────────────────────────────────

class UserModel {
  final String uid;
  final String username;
  final String email;
  final String bio;
  final String photoUrl;
  final int    postsCount;
  final int    totalReacts;
  final List<String> circle;
  final bool   isPrivate; // SPEC #4

  const UserModel({
    required this.uid,
    required this.username,
    required this.email,
    this.bio         = '',
    this.photoUrl    = '',
    this.postsCount  = 0,
    this.totalReacts = 0,
    this.circle      = const [],
    this.isPrivate   = false,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String docId) {
    return UserModel(
      uid:         docId,
      username:    map['username']    ?? '',
      email:       map['email']       ?? '',
      bio:         map['bio']         ?? '',
      photoUrl:    map['photoUrl']    ?? '',
      postsCount:  map['postsCount']  ?? 0,
      totalReacts: map['totalReacts'] ?? 0,
      circle:      List<String>.from(map['circle'] ?? []),
      isPrivate:   map['isPrivate']   ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'username':    username,
      'email':       email,
      'bio':         bio,
      'photoUrl':    photoUrl,
      'postsCount':  postsCount,
      'totalReacts': totalReacts,
      'circle':      circle,
      'isPrivate':   isPrivate,
    };
  }

  UserModel copyWith({
    String?       username,
    String?       bio,
    String?       photoUrl,
    int?          postsCount,
    int?          totalReacts,
    List<String>? circle,
    bool?         isPrivate,
  }) {
    return UserModel(
      uid:         uid,
      username:    username    ?? this.username,
      email:       email,
      bio:         bio         ?? this.bio,
      photoUrl:    photoUrl    ?? this.photoUrl,
      postsCount:  postsCount  ?? this.postsCount,
      totalReacts: totalReacts ?? this.totalReacts,
      circle:      circle      ?? this.circle,
      isPrivate:   isPrivate   ?? this.isPrivate,
    );
  }
}