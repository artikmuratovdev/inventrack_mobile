import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../state/app_controller.dart';
import '../widgets/status_badge.dart';
import 'equipment_detail_screen.dart';

class QrScannerTab extends StatefulWidget {
  const QrScannerTab({super.key, required this.controller});

  final AppController controller;

  @override
  State<QrScannerTab> createState() => _QrScannerTabState();
}

class _QrScannerTabState extends State<QrScannerTab> {
  final _manualCtrl = TextEditingController();
  final _scannerController = MobileScannerController();
  bool _processing = false;
  String? _error;

  @override
  void dispose() {
    _manualCtrl.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _lookupCode(String raw) async {
    if (_processing || raw.trim().isEmpty) return;
    setState(() {
      _processing = true;
      _error = null;
    });

    try {
      final found = await widget.controller.firestore.findEquipmentByQrOrCode(
        raw,
        currentUser: widget.controller.user!,
      );
      if (!mounted) return;
      if (found == null) {
        setState(() {
          _error = 'Ushbu kod bo‘yicha jihoz topilmadi: "$raw"';
        });
      } else {
        await _scannerController.stop();
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EquipmentDetailScreen(
              controller: widget.controller,
              equipmentId: found.id,
            ),
          ),
        );
        if (mounted) {
          await _scannerController.start();
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                child: SizedBox(
                  height: 300,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        controller: _scannerController,
                        onDetect: (capture) {
                          for (final barcode in capture.barcodes) {
                            final value = barcode.rawValue;
                            if (value != null && value.isNotEmpty) {
                              _lookupCode(value);
                              break;
                            }
                          }
                        },
                        errorBuilder: (context, error) => Container(
                          color: const Color(0xFF0F172A),
                          padding: const EdgeInsets.all(20),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.videocam_off_outlined,
                                color: Colors.white70,
                                size: 36,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Kamerani ishga tushirib bo‘lmadi.\nPastdagi maydon orqali inventar raqamini kiriting.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Center(
                        child: Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: CircleAvatar(
                          backgroundColor: Colors.black54,
                          child: IconButton(
                            icon: const Icon(
                              Icons.flashlight_on_outlined,
                              color: Colors.white,
                            ),
                            onPressed: () => _scannerController.toggleTorch(),
                          ),
                        ),
                      ),
                      if (_processing)
                        Container(
                          color: Colors.black45,
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'QR kodni kameraga tuting',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Web tizimdan chop etilgan QR stiker yoki jihoz ID/inventar raqamini skanerlang.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Text(
              _error!,
              style: const TextStyle(fontSize: 13, color: Color(0xFFB91C1C)),
            ),
          ),
        ],
        const SizedBox(height: 16),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Qo‘lda qidirish (zaxira usul)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _manualCtrl,
                decoration: const InputDecoration(
                  hintText: 'Masalan: INV-2026-001 yoki eq-1001',
                  prefixIcon: Icon(Icons.qr_code_2),
                ),
                onSubmitted: _lookupCode,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed:
                    _processing ? null : () => _lookupCode(_manualCtrl.text),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1D4ED8),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Jihoz kartasini ochish'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
