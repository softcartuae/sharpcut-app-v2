import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sharp_cut/domain/booking/models/offer_details_model.dart';

class OfferDetailsBanner extends StatelessWidget {
  final OfferDetailsModel offer;
  final bool isDark;

  const OfferDetailsBanner({
    super.key,
    required this.offer,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final String? discountText = offer.formattedDiscount;
    final String? promoCode = offer.promoCode?.trim();
    final String title = (offer.title?.trim().isNotEmpty ?? false)
        ? offer.title!.trim()
        : 'Offer Order';

    final Color bgColor = isDark
        ? const Color(0xFFFFA726).withValues(alpha: 0.16)
        : const Color(0xFFFFF3E0);
    final Color borderColor = isDark
        ? const Color(0xFFFFB74D).withValues(alpha: 0.6)
        : const Color(0xFFFFB74D);
    final Color accentColor = isDark
        ? const Color(0xFFFFCC80)
        : const Color(0xFFE65100);
    final Color titleColor = isDark ? Colors.white : Colors.black87;
    final Color chipBgColor = isDark
        ? const Color(0xFFFFA726).withValues(alpha: 0.25)
        : const Color(0xFFFFE0B2);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.local_offer_rounded, size: 18, color: accentColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'OFFER ORDER',
                  style: GoogleFonts.rajdhani(
                    color: accentColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.rajdhani(
                    color: titleColor,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    height: 1.1,
                  ),
                ),
                if ((discountText != null && discountText.isNotEmpty) ||
                    (promoCode != null && promoCode.isNotEmpty)) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (discountText != null && discountText.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: chipBgColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            discountText,
                            style: GoogleFonts.rajdhani(
                              color: accentColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      if (promoCode != null && promoCode.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: chipBgColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            promoCode,
                            style: GoogleFonts.rajdhani(
                              color: accentColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

