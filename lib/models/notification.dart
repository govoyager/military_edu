
enum NotificationType {
  systemUpdate,
  squadInvite,
  mention,
}

class AppNotification {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final Map<String, dynamic>? data;
  final DateTime timestamp;
  final bool isRead;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    this.data,
    required this.timestamp,
    this.isRead = false,
  });

  factory AppNotification.fromFirestore(Map<String, dynamic> data, String id) {
    NotificationType type = NotificationType.systemUpdate;
    if (data['type'] == 'squadInvite') {
      type = NotificationType.squadInvite;
    } else if (data['type'] == 'mention') {
      type = NotificationType.mention;
    }

    return AppNotification(
      id: id,
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      type: type,
      data: data['data'],
      timestamp: (data['timestamp'] as dynamic)?.toDate() ?? DateTime.now(),
      isRead: data['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    String typeStr = 'systemUpdate';
    if (type == NotificationType.squadInvite) {
      typeStr = 'squadInvite';
    } else if (type == NotificationType.mention) {
      typeStr = 'mention';
    }

    return {
      'title': title,
      'message': message,
      'type': typeStr,
      'data': data,
      'timestamp': timestamp,
      'isRead': isRead,
    };
  }
}
