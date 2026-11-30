class CheckoutPaymentMethod {
  const CheckoutPaymentMethod({required this.name, required this.code});

  final String name;
  final String code;

  bool get isCash => code.toUpperCase() == 'CASH';
  bool get isOpenBill => code.toUpperCase() == 'OPEN_BILL';
}

class CheckoutSettings {
  const CheckoutSettings({
    required this.taxPercentage,
    required this.serviceCharge,
    this.storeName = '',
    this.address = '',
    this.logoUrl = '',
  });

  final num taxPercentage;
  final num serviceCharge;
  final String storeName;
  final String address;
  final String logoUrl;
}

class CheckoutAmountBreakdown {
  const CheckoutAmountBreakdown({
    required this.subtotal,
    required this.discountAmount,
    required this.taxableSubtotal,
    required this.taxPercentage,
    required this.taxAmount,
    required this.serviceCharge,
    required this.totalAmount,
  });

  factory CheckoutAmountBreakdown.calculate({
    required num taxableSubtotal,
    required num discountAmount,
    required CheckoutSettings settings,
    required bool useServiceCharge,
  }) {
    final taxAmount =
        (taxableSubtotal * settings.taxPercentage / 100).round();
    final serviceCharge = useServiceCharge ? settings.serviceCharge : 0;
    return CheckoutAmountBreakdown(
      subtotal: taxableSubtotal + discountAmount,
      discountAmount: discountAmount,
      taxableSubtotal: taxableSubtotal,
      taxPercentage: settings.taxPercentage,
      taxAmount: taxAmount,
      serviceCharge: serviceCharge,
      totalAmount: (taxableSubtotal + taxAmount + serviceCharge).round(),
    );
  }

  final num subtotal;
  final num discountAmount;
  final num taxableSubtotal;
  final num taxPercentage;
  final num taxAmount;
  final num serviceCharge;
  final num totalAmount;
}

class CheckoutResult {
  const CheckoutResult({
    required this.id,
    required this.status,
    required this.totalAmount,
    required this.paymentMethod,
    required this.paidAmount,
    required this.changeAmount,
    required this.createdAt,
    this.subtotal,
    this.taxAmount,
    this.serviceCharge,
    this.discountAmount,
    this.items = const [],
    this.notes = '',
    this.tableNumber = '',
    this.memberName = '',
    this.isOffline = false,
    this.isOpenBill = false,
    this.outletName = '',
    this.cashierName = '',
  });

  final String id;
  final String status;
  final num totalAmount;
  final String paymentMethod;
  final num paidAmount;
  final num changeAmount;
  final DateTime? createdAt;
  final num? subtotal;
  final num? taxAmount;
  final num? serviceCharge;
  final num? discountAmount;
  final List<CheckoutResultItem> items;
  final String notes;
  final String tableNumber;
  final String memberName;
  final bool isOffline;
  final bool isOpenBill;
  final String outletName;
  final String cashierName;

  CheckoutResult withFallbackDetails({
    String outletName = '',
    String tableNumber = '',
    String memberName = '',
  }) => CheckoutResult(
    id: id,
    status: status,
    totalAmount: totalAmount,
    paymentMethod: paymentMethod,
    paidAmount: paidAmount,
    changeAmount: changeAmount,
    createdAt: createdAt,
    subtotal: subtotal,
    taxAmount: taxAmount,
    serviceCharge: serviceCharge,
    discountAmount: discountAmount,
    items: items,
    notes: notes,
    tableNumber: this.tableNumber.isEmpty ? tableNumber : this.tableNumber,
    memberName: this.memberName.isEmpty ? memberName : this.memberName,
    isOffline: isOffline,
    isOpenBill: isOpenBill,
    outletName: this.outletName.isEmpty ? outletName : this.outletName,
    cashierName: cashierName,
  );
}

class CheckoutResultItem {
  const CheckoutResultItem({
    required this.productName,
    required this.quantity,
    required this.price,
    this.selectedVariants = const [],
    this.notes = '',
  });

  final String productName;
  final int quantity;
  final num price;
  final List<CheckoutResultVariant> selectedVariants;
  final String notes;
}

class CheckoutResultVariant {
  const CheckoutResultVariant({
    required this.groupName,
    required this.optionName,
    this.optionId,
    this.priceAdjustment = 0,
  });

  final String groupName;
  final String optionName;
  final String? optionId;
  final num priceAdjustment;
}

class TransactionRecord {
  const TransactionRecord({
    required this.id,
    required this.status,
    required this.totalAmount,
    required this.paymentMethod,
    required this.paidAmount,
    required this.changeAmount,
    required this.createdAt,
    required this.items,
    this.notes = '',
    this.subtotal = 0,
    this.taxAmount = 0,
    this.serviceCharge = 0,
    this.discountAmount = 0,
    this.cogs = 0,
    this.refundAmount = 0,
    this.outletName = '',
    this.outletId = '',
    this.cashierName = '',
    this.cashierId = '',
    this.memberName = '',
    this.memberId = '',
    this.memberPhoneNumber = '',
    this.tableNumber = '',
    this.refundReason = '',
    this.refundedAt,
    this.refundedBy = '',
  });

  final String id;
  final String status;
  final num totalAmount;
  final String paymentMethod;
  final num paidAmount;
  final num changeAmount;
  final DateTime? createdAt;
  final List<TransactionRecordItem> items;
  final String notes;
  final num subtotal;
  final num taxAmount;
  final num serviceCharge;
  final num discountAmount;
  final num cogs;
  final num refundAmount;
  final String outletName;
  final String outletId;
  final String cashierName;
  final String cashierId;
  final String memberName;
  final String memberId;
  final String memberPhoneNumber;
  final String tableNumber;
  final String refundReason;
  final DateTime? refundedAt;
  final String refundedBy;

  bool get isPending =>
      status.toLowerCase() == 'pending' ||
      status.toLowerCase() == 'offline_open_bill';

  TransactionRecord withFallbackDetails(TransactionRecord fallback) =>
      TransactionRecord(
        id: id,
        status: status,
        totalAmount: totalAmount,
        paymentMethod: paymentMethod,
        paidAmount: paidAmount,
        changeAmount: changeAmount,
        createdAt: createdAt,
        items: items,
        notes: notes,
        subtotal: subtotal,
        taxAmount: taxAmount,
        serviceCharge: serviceCharge,
        discountAmount: discountAmount,
        cogs: cogs,
        refundAmount: refundAmount,
        outletName: outletName.isEmpty ? fallback.outletName : outletName,
        outletId: outletId.isEmpty ? fallback.outletId : outletId,
        cashierName: cashierName.isEmpty ? fallback.cashierName : cashierName,
        cashierId: cashierId.isEmpty ? fallback.cashierId : cashierId,
        memberName: memberName.isEmpty ? fallback.memberName : memberName,
        memberId: memberId.isEmpty ? fallback.memberId : memberId,
        memberPhoneNumber: memberPhoneNumber.isEmpty
            ? fallback.memberPhoneNumber
            : memberPhoneNumber,
        tableNumber: tableNumber.isEmpty ? fallback.tableNumber : tableNumber,
        refundReason: refundReason.isEmpty
            ? fallback.refundReason
            : refundReason,
        refundedAt: refundedAt ?? fallback.refundedAt,
        refundedBy: refundedBy.isEmpty ? fallback.refundedBy : refundedBy,
      );
}

class TransactionRecordItem {
  const TransactionRecordItem({
    required this.productName,
    required this.quantity,
    required this.price,
    this.productId = '',
    this.notes = '',
    this.selectedVariants = const [],
  });

  final String productName;
  final int quantity;
  final num price;
  final String productId;
  final String notes;
  final List<CheckoutResultVariant> selectedVariants;
}
