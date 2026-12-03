import 'package:sharp_cut/utils/helpers/convertion.dart';

class OfferDetailsModel {
  final int? id;
  final int? shopId;
  final String? title;
  final String? description;
  final String? promoCode;
  final String? discountType;
  final double? discountValue;
  final String? startDate;
  final String? endDate;
  final String? bannerImage;
  final bool? isActive;

  const OfferDetailsModel({
    this.id,
    this.shopId,
    this.title,
    this.description,
    this.promoCode,
    this.discountType,
    this.discountValue,
    this.startDate,
    this.endDate,
    this.bannerImage,
    this.isActive,
  });

  factory OfferDetailsModel.fromJson(Map<String, dynamic> json) {
    return OfferDetailsModel(
      id: json['id'] ?? json['offer_id'],
      shopId: json['shop_id'],
      title: json['title'],
      description: json['description'],
      promoCode: json['promo_code'],
      discountType: json['discount_type'],
      discountValue: toDouble(json['discount_value']),
      startDate: json['start_date'],
      endDate: json['end_date'],
      bannerImage: json['banner_image'],
      isActive: json['is_active'] is bool
          ? json['is_active'] as bool
          : json['is_active'] == 1,
    );
  }

  String? get formattedDiscount {
    final value = discountValue;
    if (value == null || value <= 0) return null;

    final String cleanValue = value == value.truncateToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(2);

    if (discountType?.toLowerCase() == 'percentage') {
      return '$cleanValue% OFF';
    }
    return 'AED $cleanValue OFF';
  }
}

