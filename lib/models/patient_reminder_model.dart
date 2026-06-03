class PatientReminderModel {
  static const String collection = 'reminders';
  static const String idPrefix = 'rem';

  String? id;
  String petId;
  String petName;
  String ownerName;
  String title;
  String message;
  DateTime scheduledAt;
  String type;
  bool isCompleted;
  int notificationId;

  PatientReminderModel({
    this.id,
    required this.petId,
    required this.petName,
    required this.ownerName,
    required this.title,
    required this.message,
    required this.scheduledAt,
    this.type = 'Kontrol',
    this.isCompleted = false,
    required this.notificationId,
  });

  bool get isOverdue =>
      !isCompleted && scheduledAt.isBefore(DateTime.now());

  bool get isUpcoming =>
      !isCompleted && !scheduledAt.isBefore(DateTime.now());

  factory PatientReminderModel.fromMap(
    Map<String, dynamic> data,
    String documentId,
  ) {
    return PatientReminderModel(
      id: documentId,
      petId: data['petId'] ?? '',
      petName: data['petName'] ?? '',
      ownerName: data['ownerName'] ?? '',
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      scheduledAt: data['scheduledAt'] != null
          ? (data['scheduledAt'] as dynamic).toDate()
          : DateTime.now(),
      type: data['type'] ?? 'Kontrol',
      isCompleted: data['isCompleted'] ?? false,
      notificationId: data['notificationId'] ?? documentId.hashCode.abs(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'petId': petId,
      'petName': petName,
      'ownerName': ownerName,
      'title': title,
      'message': message,
      'scheduledAt': scheduledAt,
      'type': type,
      'isCompleted': isCompleted,
      'notificationId': notificationId,
    };
  }
}
