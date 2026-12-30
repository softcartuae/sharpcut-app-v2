class BranchModel {
  final int? id;
  final String? name;
  final String? description;
  final String? address;
  final String? vatNo;
  final String? mode;
  final bool? isChair;
  final bool? isCashier;
  final num? syncTime;
  final bool isChargeOrServiceCanEdit;
  final bool isVatIncluded;
  final bool isShopExpenses;
  final bool isUserExpenses;

  BranchModel({
    this.id,
    this.name,
    this.description,
    this.address,
    this.mode,
    this.vatNo,
    this.isChair,
    this.isCashier,
    this.syncTime,
    required this.isVatIncluded,
    this.isShopExpenses = false,
    this.isUserExpenses = false,
    required this.isChargeOrServiceCanEdit,
  });

  factory BranchModel.fromJson(Map<String, dynamic> json) {
    num syncTime = (json['sync_time'] ?? 15);

    if (syncTime < 15) {
      syncTime = 15;
    }

    return BranchModel(
      isVatIncluded: json['is_vat'] ?? false,
      isShopExpenses:
          json['is_branch_expenses'] ?? json['is_shop_expenses'] ?? false,
      isUserExpenses: json['is_user_expenses'] ?? false,
      isChargeOrServiceCanEdit: json['is_service_price_editable'] ?? false,
      id: json['id'],
      name: json['name'],
      description: json['description'],
      address: json['address'],
      vatNo: json['vat_no'],
      mode: json['mode'],
      isChair: json['is_chair'],
      isCashier: json['is_cashier'],
      syncTime: syncTime,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'address': address,
      'vat_no': vatNo,
      'mode': mode,
      'is_chair': isChair,
      'is_cashier': isCashier,
      'sync_time': syncTime,
      'is_vat': isVatIncluded,
      'is_service_price_editable': isChargeOrServiceCanEdit,
      'is_branch_expenses': isShopExpenses,
      'is_user_expenses': isUserExpenses,
    };
  }
}

