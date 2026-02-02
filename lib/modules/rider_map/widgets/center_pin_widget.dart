import 'package:flutter/material.dart';

/// Center pin widget that stays fixed in the middle of the map
class CenterPinWidget extends StatelessWidget {
  final bool isLoading;
  
  const CenterPinWidget({
    super.key,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Pin shadow
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
            // Pin icon
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(
                      Icons.location_on,
                      color: Colors.green,
                      size: 32,
                    ),
            ),
            // Pin tail
            Container(
              width: 2,
              height: 20,
              color: Colors.green,
            ),
            // Pin tip (invisible spacer to align tip with actual location)
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
