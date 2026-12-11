import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Tombol Mikrofon Speech-to-Text berbahasa Indonesia (id-ID) untuk Chatbot.
/// Menangani izin mikrofon, ketersediaan hardware, error layanan, dan status aktif.
class VoiceMicButton extends StatefulWidget {
  final TextEditingController textController;
  final ValueChanged<bool>? onListeningChanged;
  final double size;

  const VoiceMicButton({
    super.key,
    required this.textController,
    this.onListeningChanged,
    this.size = 44,
  });

  @override
  State<VoiceMicButton> createState() => _VoiceMicButtonState();
}

class _VoiceMicButtonState extends State<VoiceMicButton>
    with SingleTickerProviderStateMixin {
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;
  bool _isInitializing = false;
  String _prefixText = '';
  String _lastInsertedText = '';
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _speech.stop();
    super.dispose();
  }

  void _setListening(bool value) {
    if (!mounted) return;
    setState(() => _isListening = value);
    if (value) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
      _pulseController.reset();
    }
    widget.onListeningChanged?.call(value);
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  String _mapSpeechError(String errorMsg) {
    final lower = errorMsg.toLowerCase();
    if (lower.contains('permission')) {
      return 'Izin mikrofon ditolak. Aktifkan izin mikrofon di Pengaturan aplikasi.';
    }
    if (lower.contains('no_match') || lower.contains('timeout')) {
      return 'Tidak ada suara yang terdeteksi. Silakan berbicara lebih jelas.';
    }
    if (lower.contains('network') || lower.contains('server')) {
      return 'Layanan pengenalan suara bermasalah. Periksa koneksi internet Anda.';
    }
    if (lower.contains('busy')) {
      return 'Mikrofon sedang digunakan aplikasi lain. Coba lagi sebentar.';
    }
    return 'Pengenalan suara gagal ($errorMsg). Silakan coba lagi.';
  }

  Future<void> _toggleListening() async {
    if (_isInitializing) return;

    if (_isListening) {
      await _speech.stop();
      _setListening(false);
      return;
    }

    setState(() => _isInitializing = true);

    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _setListening(false);
          }
        },
        onError: (error) {
          _setListening(false);
          _showErrorSnackBar(_mapSpeechError(error.errorMsg));
        },
      );

      if (!mounted) return;

      if (!available) {
        setState(() => _isInitializing = false);
        _showErrorSnackBar(
          'Mikrofon atau layanan pengenalan suara tidak tersedia di perangkat ini.',
        );
        return;
      }

      final hasPerm = await _speech.hasPermission;
      if (!hasPerm) {
        setState(() => _isInitializing = false);
        _showErrorSnackBar(
          'Izin akses mikrofon diperlukan untuk fitur input suara.',
        );
        return;
      }

      // Simpan teks yang sudah ada sebelumnya agar tidak hilang
      final existing = widget.textController.text.trim();
      _prefixText = existing.isNotEmpty ? '$existing ' : '';
      _lastInsertedText = widget.textController.text;

      setState(() => _isInitializing = false);
      _setListening(true);

      await _speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: 'id_ID',
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: true,
          listenFor: const Duration(seconds: 45),
          pauseFor: const Duration(seconds: 4),
        ),
        onResult: (result) {
          if (!mounted) return;
          final recognized = result.recognizedWords.trim();
          if (recognized.isEmpty) return;

          // Jika user baru saja menekan Kirim (kolom dikosongkan), jangan isi ulang teks lama
          if (_lastInsertedText.isNotEmpty && widget.textController.text.isEmpty) {
            _speech.stop();
            _setListening(false);
            return;
          }

          final combined = '$_prefixText$recognized';
          _lastInsertedText = combined;
          widget.textController.value = TextEditingValue(
            text: combined,
            selection: TextSelection.collapsed(offset: combined.length),
          );

          if (result.finalResult) {
            _setListening(false);
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isInitializing = false);
      }
      _setListening(false);
      _showErrorSnackBar('Gagal mengaktifkan mikrofon: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: _isListening ? 'Hentikan rekaman suara' : 'Bicara (Bahasa Indonesia)',
      child: GestureDetector(
        onTap: _toggleListening,
        child: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final scale = _isListening ? 1.0 + (_pulseController.value * 0.12) : 1.0;
            return Transform.scale(
              scale: scale,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: _isListening
                      ? const Color(0xFFDC2626)
                      : const Color(0xFFEAF2E3),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _isListening
                        ? const Color(0xFFDC2626)
                        : const Color(0xFFC5D8B6),
                  ),
                ),
                child: _isInitializing
                    ? const Padding(
                        padding: EdgeInsets.all(11),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF518427),
                        ),
                      )
                    : Icon(
                        _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                        color: _isListening ? Colors.white : const Color(0xFF518427),
                        size: 22,
                      ),
              ),
            );
          },
        ),
      ),
    );
  }
}
