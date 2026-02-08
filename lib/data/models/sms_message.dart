import 'package:equatable/equatable.dart';

/// Classification result for an SMS message.
enum MessageType {
  personal, // Important personal messages
  promotional, // Marketing / promotional SMS
  transactional, // OTPs, bank alerts, delivery updates
  deal, // Contains an actionable deal/offer
}

/// Direction of a message (incoming vs outgoing).
enum MessageDirection {
  incoming,
  outgoing,
}

/// Delivery status for outgoing messages.
enum DeliveryStatus {
  none, // Not applicable (incoming messages)
  pending, // Being sent
  sent, // Accepted by carrier
  delivered, // Reached recipient
  failed, // Delivery failed
}

class SmsMessage extends Equatable {
  final int? id;
  final String sender;
  final String body;
  final DateTime receivedAt;
  final bool isRead;
  final MessageType type;
  final int? dealId; // Foreign key to associated deal, if any
  final bool isArchived;
  final MessageDirection direction;
  final DeliveryStatus deliveryStatus;
  final String? threadId; // Conversation thread grouping key
  final String? mediaUri; // MMS media URI

  const SmsMessage({
    this.id,
    required this.sender,
    required this.body,
    required this.receivedAt,
    this.isRead = false,
    this.type = MessageType.personal,
    this.dealId,
    this.isArchived = false,
    this.direction = MessageDirection.incoming,
    this.deliveryStatus = DeliveryStatus.none,
    this.threadId,
    this.mediaUri,
  });

  SmsMessage copyWith({
    int? id,
    String? sender,
    String? body,
    DateTime? receivedAt,
    bool? isRead,
    MessageType? type,
    int? dealId,
    bool? isArchived,
    MessageDirection? direction,
    DeliveryStatus? deliveryStatus,
    String? threadId,
    String? mediaUri,
  }) {
    return SmsMessage(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      body: body ?? this.body,
      receivedAt: receivedAt ?? this.receivedAt,
      isRead: isRead ?? this.isRead,
      type: type ?? this.type,
      dealId: dealId ?? this.dealId,
      isArchived: isArchived ?? this.isArchived,
      direction: direction ?? this.direction,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      threadId: threadId ?? this.threadId,
      mediaUri: mediaUri ?? this.mediaUri,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'sender': sender,
      'body': body,
      'receivedAt': receivedAt.millisecondsSinceEpoch,
      'isRead': isRead ? 1 : 0,
      'type': type.index,
      'dealId': dealId,
      'isArchived': isArchived ? 1 : 0,
      'direction': direction.index,
      'deliveryStatus': deliveryStatus.index,
      'threadId': threadId,
      'mediaUri': mediaUri,
    };
  }

  factory SmsMessage.fromMap(Map<String, dynamic> map) {
    return SmsMessage(
      id: map['id'] as int?,
      sender: map['sender'] as String? ?? '',
      body: map['body'] as String? ?? '',
      receivedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['receivedAt'] as int?) ?? 0,
      ),
      isRead: (map['isRead'] as int?) == 1,
      type: MessageType.values[(map['type'] as int?) ?? 0],
      dealId: map['dealId'] as int?,
      isArchived: (map['isArchived'] as int?) == 1,
      direction: MessageDirection
          .values[(map['direction'] as int?) ?? 0],
      deliveryStatus: DeliveryStatus
          .values[(map['deliveryStatus'] as int?) ?? 0],
      threadId: map['threadId'] as String?,
      mediaUri: map['mediaUri'] as String?,
    );
  }

  @override
  List<Object?> get props => [
    id,
    sender,
    body,
    receivedAt,
    isRead,
    type,
    dealId,
    isArchived,
    direction,
    deliveryStatus,
    threadId,
    mediaUri,
  ];
}
