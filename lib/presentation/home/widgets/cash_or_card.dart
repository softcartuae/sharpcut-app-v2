import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sharp_cut/cubit/booking/booking_cubit.dart';
import 'package:sharp_cut/cubit/booking/booking_state.dart';
import 'package:sharp_cut/domain/booking/models/offer_details_model.dart';
import 'package:sharp_cut/presentation/home/widgets/offer_details_banner.dart';
import 'package:sharp_cut/presentation/home/widgets/quick_payment_editable_field.dart';
import 'package:sharp_cut/presentation/home/widgets/quick_payment_read_only_field.dart';
import 'package:sharp_cut/utils/helpers/toast_helper.dart';

Future<void> showQuickPaymentPopup(
  BuildContext context,
  Function(double discount) onCashSelected,
  Function(double discount) onCreditCardSelected,
  Function(double discount) onUnPaid, {
  required double total,
  required double discount,
  required double grandTotal,
  double? walletAmount,
  Function(double discount)? onWalletSelected,
  OfferDetailsModel? offerDetails,
}) async {
  return showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return QuickPaymentDialog(
        total: total,
        initialDiscount: discount,
        onCashSelected: onCashSelected,
        onCreditCardSelected: onCreditCardSelected,
        onUnPaid: onUnPaid,
        walletAmount: walletAmount,
        onWalletSelected: onWalletSelected,
        offerDetails: offerDetails,
      );
    },
  );
}

class QuickPaymentDialog extends StatefulWidget {
  final double total;
  final double initialDiscount;
  final Function(double discount) onCashSelected;
  final Function(double discount) onCreditCardSelected;
  final Function(double discount) onUnPaid;
  final double? walletAmount;
  final Function(double discount)? onWalletSelected;
  final OfferDetailsModel? offerDetails;

  const QuickPaymentDialog({
    super.key,
    required this.total,
    required this.initialDiscount,
    required this.onCashSelected,
    required this.onCreditCardSelected,
    required this.onUnPaid,
    this.walletAmount,
    this.onWalletSelected,
    this.offerDetails,
  });

  @override
  State<QuickPaymentDialog> createState() => _QuickPaymentDialogState();
}

class _QuickPaymentDialogState extends State<QuickPaymentDialog> {
  late TextEditingController _discountController;
  late double _grandTotal;
  late double _uiGrandTotal;

  @override
  void initState() {
    super.initState();
    _discountController = TextEditingController(
      text: widget.initialDiscount == 0
          ? ''
          : widget.initialDiscount.toString(),
    );
    _grandTotal = widget.total - widget.initialDiscount;
    _uiGrandTotal = _grandTotal;
    _discountController.addListener(_updateGrandTotal);
  }

  void _updateGrandTotal() {
    final double discount = double.tryParse(_discountController.text) ?? 0.0;
    setState(() {
      _uiGrandTotal = widget.total - discount;
    });
  }

  void _submitWithValidation(Function(double discount) onSelect) {
    final double discount = double.tryParse(_discountController.text) ?? 0.0;
    if (discount > widget.total) {
      ToastHelper.showError("Discount cannot be greater than Total");
      return;
    }
    Navigator.of(context).pop();
    onSelect(discount);
  }

  @override
  void dispose() {
    _discountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Wallet implementation temporarily commented out / hidden from UI
    // final bool showWallet = false;
    /*
    final bool showWallet =
        widget.walletAmount != null &&
        widget.onWalletSelected != null &&
        widget.walletAmount! >= _uiGrandTotal;
    */

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: const Color(0xFFF3E5F5),
      child: Container(
        width: 350,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 48,
              width: double.infinity,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    "Quick Payment",
                    style: GoogleFonts.rajdhani(
                      fontSize: 24,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.black),
                      onPressed: () => Navigator.of(context).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (widget.offerDetails != null) ...[
              OfferDetailsBanner(offer: widget.offerDetails!, isDark: false),
              const SizedBox(height: 14),
            ],
            QuickPaymentReadOnlyField(
              label: "Total :",
              value: widget.total.toStringAsFixed(2),
            ),
            const SizedBox(height: 10),
            QuickPaymentEditableField(
              label: "Discount :",
              controller: _discountController,
            ),
            const SizedBox(height: 10),
            QuickPaymentReadOnlyField(
              label: "Grand Total :",
              value: _uiGrandTotal.toStringAsFixed(2),
            ),
            /* Wallet UI temporarily hidden
            if (showWallet) ...[
              const SizedBox(height: 10),
              QuickPaymentReadOnlyField(
                label: "Wallet :",
                value: widget.walletAmount!.toStringAsFixed(2),
              ),
            ],
            */
            const SizedBox(height: 30),
            BlocBuilder<BookingCubit, BookingState>(
              builder: (context, state) {
                final isLoading = state is BookingLoading;
                return Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isLoading
                            ? null
                            : () => _submitWithValidation(widget.onCashSelected),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isLoading
                              ? Colors.grey
                              : const Color(0xFF4CAF50),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text(
                          "Cash",
                          style: GoogleFonts.rajdhani(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: isLoading
                            ? null
                            : () => _submitWithValidation(widget.onCreditCardSelected),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isLoading
                              ? Colors.grey
                              : Colors.white,
                          foregroundColor: Colors.black87,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(color: Colors.grey.shade300),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                        ),
                        child: Text(
                          "Card",
                          style: GoogleFonts.rajdhani(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      /* Wallet button temporarily commented out
                      child: showWallet
                          ? ElevatedButton(
                              onPressed: isLoading
                                  ? null
                                  : () => _submitWithValidation(widget.onWalletSelected!),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isLoading
                                    ? Colors.grey
                                    : const Color(0xFF8E24AA),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              child: Text(
                                "Wallet",
                                style: GoogleFonts.rajdhani(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : ElevatedButton(
                      */
                      child: ElevatedButton(
                              onPressed: isLoading
                                  ? null
                                  : () => _submitWithValidation(widget.onUnPaid),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isLoading
                                    ? Colors.grey
                                    : Colors.white,
                                foregroundColor: Colors.black87,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  side: BorderSide(color: Colors.grey.shade300),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                elevation: 0,
                              ),
                              child: Text(
                                "Unpaid",
                                style: GoogleFonts.rajdhani(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
