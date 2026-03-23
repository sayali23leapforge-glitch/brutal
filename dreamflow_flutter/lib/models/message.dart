enum MessageSender { me, them }

class Message {
  final String id;
  final String text;
  final String senderUid;
  final String senderUsername;
  final String receiverUid;
  final String receiverUsername;
  final String timestamp;
  final bool isRead;

  Message({
    required this.id,
    required this.text,
    required this.senderUid,
    required this.senderUsername,
    required this.receiverUid,
    required this.receiverUsername,
    required this.timestamp,
    this.isRead = false,
  });

  MessageSender getSender(String currentUid) {
    return senderUid == currentUid ? MessageSender.me : MessageSender.them;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'senderUid': senderUid,
      'senderUsername': senderUsername,
      'receiverUid': receiverUid,
      'receiverUsername': receiverUsername,
      'timestamp': timestamp,
      'isRead': isRead,
    };
  }

  factory Message.fromJson(String id, Map<dynamic, dynamic> json) {
    return Message(
      id: id,
      text: json['text'] ?? '',
      senderUid: json['senderUid'] ?? '',
      senderUsername: json['senderUsername'] ?? '',
      receiverUid: json['receiverUid'] ?? '',
      receiverUsername: json['receiverUsername'] ?? '',
      timestamp: json['timestamp'] ?? '',
      isRead: json['isRead'] ?? false,
    );
  }
}
