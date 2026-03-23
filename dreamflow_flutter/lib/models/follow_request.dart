enum FollowRequestStatus { pending, accepted, awaitingConfirmation, confirmed, rejected }

class FollowRequest {
  final String id;
  final String fromUsername;
  final String fromUid;
  final String toUsername;
  final String toUid;
  final int age;
  final String photo;
  final String timestamp;
  FollowRequestStatus status;

  FollowRequest({
    required this.id,
    required this.fromUsername,
    required this.fromUid,
    required this.toUsername,
    required this.toUid,
    required this.age,
    required this.photo,
    required this.timestamp,
    required this.status,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fromUsername': fromUsername,
      'fromUid': fromUid,
      'toUsername': toUsername,
      'toUid': toUid,
      'age': age,
      'photo': photo,
      'timestamp': timestamp,
      'status': status.toString().split('.').last,
    };
  }

  factory FollowRequest.fromJson(String id, Map<dynamic, dynamic> json) {
    return FollowRequest(
      id: id,
      fromUsername: json['fromUsername'] ?? '',
      fromUid: json['fromUid'] ?? '',
      toUsername: json['toUsername'] ?? '',
      toUid: json['toUid'] ?? '',
      age: json['age'] is int ? json['age'] : int.tryParse(json['age'].toString()) ?? 0,
      photo: json['photo'] ?? '',
      timestamp: json['timestamp'] ?? '',
      status: _parseStatus(json['status']),
    );
  }

  static FollowRequestStatus _parseStatus(dynamic status) {
    if (status == null) return FollowRequestStatus.pending;
    final statusStr = status.toString().toLowerCase();
    switch (statusStr) {
      case 'accepted':
        return FollowRequestStatus.accepted;
      case 'awaitingconfirmation':
        return FollowRequestStatus.awaitingConfirmation;
      case 'confirmed':
        return FollowRequestStatus.confirmed;
      case 'rejected':
        return FollowRequestStatus.rejected;
      default:
        return FollowRequestStatus.pending;
    }
  }

  FollowRequest copyWith({
    String? id,
    String? fromUsername,
    String? fromUid,
    String? toUsername,
    String? toUid,
    int? age,
    String? photo,
    String? timestamp,
    FollowRequestStatus? status,
  }) {
    return FollowRequest(
      id: id ?? this.id,
      fromUsername: fromUsername ?? this.fromUsername,
      fromUid: fromUid ?? this.fromUid,
      toUsername: toUsername ?? this.toUsername,
      toUid: toUid ?? this.toUid,
      age: age ?? this.age,
      photo: photo ?? this.photo,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
    );
  }
}
