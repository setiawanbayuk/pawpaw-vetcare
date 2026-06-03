class NotificationLogModel {
  final String id;
  final String reminderId;
  final String petId;
  final String petName;
  final String title;
  final String body;
  final DateTime receivedAt;
  bool isRead;

  NotificationLogModel({
    required this.id,
    required this.reminderId,
    required this.petId,
    required this.petName,
    required this.title,
    required this.body,
    required this.receivedAt,
    this.isRead = false,
  });

  factory NotificationLogModel.fromJson(Map<String, dynamic> json) {
    return NotificationLogModel(
      id: json['id'] ?? '',
      reminderId: json['reminderId'] ?? '',
      petId: json['petId'] ?? '',
      petName: json['petName'] ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      receivedAt: DateTime.tryParse(json['receivedAt'] ?? '') ?? DateTime.now(),
      isRead: json['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reminderId': reminderId,
      'petId': petId,
      'petName': petName,
      'title': title,
      'body': body,
      'receivedAt': receivedAt.toIso8601String(),
      'isRead': isRead,
    };
  }
}
