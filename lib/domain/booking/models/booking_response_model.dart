import 'package:sharp_cut/domain/home/models/staff_model.dart';
import 'package:sharp_cut/utils/helpers/convertion.dart';

import 'booking_detail_model.dart';
import 'customer_booking_service_model.dart';
import 'customer_model.dart';
import 'offer_details_model.dart';
import 'payment_model.dart';

export 'booking_detail_model.dart';
export 'customer_booking_service_model.dart';
export 'customer_model.dart';
export 'offer_details_model.dart';
export 'payment_model.dart';

class BookingResponseModel {
  final int? id;
  final int? onlineBookingId;
  final String? appId;
  final int? chairId;
  final int? userId;
  final String? customerName;
  final String? customerNumber;
  final CustomerModel? customer;
  final String? transactionDate;
  final String? invoiceNo;
  final String? invoiceDate;
  final String? status;
  final double? discount;
  final String? createdAt;
  final StaffModel? staff;
  final List<BookingDetail>? details;
  final List<CustomerBookingService>? customerBookingServices;
  final double? subtotal;
  final double? taxTotal;
  final double? finalTotal;
  final double? finalTotalbefore;
  final String? paymentStatus;
  final double? totalPayment;
  final String? endTime;
  final List<PaymentModel>? payments;
  final OfferDetailsModel? offerDetails;

  BookingResponseModel({
    this.id,
    this.onlineBookingId,
    this.appId,
    this.chairId,
    this.userId,
    this.customerName,
    this.customerNumber,
    this.customer,
    this.transactionDate,
    this.invoiceNo,
    this.invoiceDate,
    this.status,
    this.createdAt,
    this.staff,
    this.details,
    this.customerBookingServices,
    this.subtotal,
    this.taxTotal,
    this.finalTotal,
    this.paymentStatus,
    this.totalPayment,
    this.payments,
    this.discount,
    this.endTime,
    this.finalTotalbefore,
    this.offerDetails,
  });

  factory BookingResponseModel.fromJson(Map<String, dynamic> json) {
 
    return BookingResponseModel(
      id: json['id'],
      onlineBookingId: json['online_booking_id'],
      staff: json['user'] != null ? StaffModel.fromJson(json['user']) : null,
      appId: json['app_id'],
      chairId: json['chair_id'],
      userId: json['user_id'],
      customerName: json['customer_name'],
      customerNumber: json['customer_number'],
      customer: json['customer'] != null
          ? CustomerModel.fromJson(json['customer'] as Map<String, dynamic>)
          : null,
      transactionDate: json['transaction_date'],
      invoiceNo: json['invoice_no'],
      invoiceDate: json['invoice_date'],
      status: json['status'],
      createdAt: json['created_at'],
      subtotal: toDouble(json['grand_total']),
      taxTotal: toDouble(json['tax_total']),
      finalTotal: toDouble(json['final_total']),
      discount: toDouble(json['discount']),
      paymentStatus: json['payment_status'],
      totalPayment: toDouble(json['total_payment']),
      endTime: json['end_time'],
      finalTotalbefore: toDouble(json['final_total_before']),
      details: json['details'] != null
          ? (json['details'] as List)
                .map((e) => BookingDetail.fromJson(e))
                .toList()
          : null,
      customerBookingServices: json['customer_booking_services'] != null
          ? (json['customer_booking_services'] as List)
                .map((e) => CustomerBookingService.fromJson(e))
                .toList()
          : null,
      payments: json['payments'] != null
          ? (json['payments'] as List)
                .map((e) => PaymentModel.fromJson(e))
                .toList()
          : null,
      offerDetails: json['offer_details'] != null
          ? OfferDetailsModel.fromJson(
              json['offer_details'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

extension BookingResponseDiscountX on BookingResponseModel {
  /// Calculates the monetary discount amount (in AED).
  ///
  /// - Priority 1: Fixed transaction discount (`discount` > 0).
  /// - Priority 2: Customer percentage discount (`customer.discount` > 0%),
  ///   calculated as `(subTotal * customer.discount) / 100`.
  double calculateEffectiveDiscount(double subTotal) {
    if (discount != null && discount! > 0) {
      return discount!;
    }
    final percent = customer?.discount ?? 0.0;
    if (percent > 0) {
      return (subTotal * percent) / 100;
    }
    return 0.0;
  }
}

extension CustomerModelDiscountX on CustomerModel {
  /// Calculates monetary discount amount (in AED) from customer percentage on [subTotal].
  double calculateDiscountAmount(double subTotal) {
    final percent = discount ?? 0.0;
    if (percent > 0) {
      return (subTotal * percent) / 100;
    }
    return 0.0;
  }
}

