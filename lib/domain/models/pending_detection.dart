import 'package:koshya/domain/models/local_date.dart';
import 'package:koshya/domain/money.dart';

/// Debit or credit direction of an unconfirmed detected alert.
enum PendingDetectionDirection { debit, credit }

/// Review state of a pending detection (`PENDING_DETECTION.state` in HLD 6).
enum PendingDetectionState { pending, postponed, dismissed }

/// Immutable model for unconfirmed detected alerts (`PENDING_DETECTION`).
///
/// Pending detections never appear in confirmed totals. Repository wiring is
/// deferred to Phase 6.
class PendingDetection {
  const PendingDetection({
    required this.id,
    required this.amount,
    required this.direction,
    required this.occurredOn,
    required this.counterparty,
    required this.reference,
    this.state = PendingDetectionState.pending,
  });

  final String id;
  final Money amount;
  final PendingDetectionDirection direction;
  final LocalDate occurredOn;
  final String counterparty;
  final String reference;
  final PendingDetectionState state;

  PendingDetection copyWith({
    String? id,
    Money? amount,
    PendingDetectionDirection? direction,
    LocalDate? occurredOn,
    String? counterparty,
    String? reference,
    PendingDetectionState? state,
  }) {
    return PendingDetection(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      direction: direction ?? this.direction,
      occurredOn: occurredOn ?? this.occurredOn,
      counterparty: counterparty ?? this.counterparty,
      reference: reference ?? this.reference,
      state: state ?? this.state,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingDetection &&
          other.id == id &&
          other.amount == amount &&
          other.direction == direction &&
          other.occurredOn == occurredOn &&
          other.counterparty == counterparty &&
          other.reference == reference &&
          other.state == state);

  @override
  int get hashCode => Object.hash(
    id,
    amount,
    direction,
    occurredOn,
    counterparty,
    reference,
    state,
  );
}
