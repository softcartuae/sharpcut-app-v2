import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sharp_cut/domain/booking/models/offer_details_model.dart';

class OfferDetailsBadge extends StatelessWidget {
  final OfferDetailsModel offer;

  const OfferDetailsBadge({super.key, required this.offer});

  @override
  Widget build(BuildContext context) {
    final String? discountText = offer.formattedDiscount;
    final String? promoCode = offer.promoCode?.trim();
    final String? title = offer.title?.trim();

    final String metaLabel = [
      if (discountText != null && discountText.isNotEmpty) discountText,
      if (promoCode != null && promoCode.isNotEmpty) promoCode,
    ].join(' • ');

    final bool hasTitle = title != null && title.isNotEmpty;
    final bool hasMeta = metaLabel.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(top: 3),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFFFB74D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.local_offer_rounded,
                size: 11,
                color: Color(0xFFE65100),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  hasTitle ? title : (hasMeta ? metaLabel : 'OFFER'),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: GoogleFonts.rajdhani(
                    color: const Color(0xFFE65100),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ),
          if (hasTitle && hasMeta)
            Padding(
              padding: const EdgeInsets.only(left: 15, top: 1),
              child: Text(
                metaLabel,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: GoogleFonts.rajdhani(
                  color: const Color(0xFFBF360C),
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

