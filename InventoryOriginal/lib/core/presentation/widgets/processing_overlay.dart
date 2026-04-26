import 'dart:async';
import 'package:flutter/material.dart';

class ProcessingOverlay extends StatefulWidget {
  final bool isVisible;
  final String title;
  final List<String> messages;
  final Widget child;

  const ProcessingOverlay({
    super.key,
    required this.isVisible,
    required this.child,
    this.title = 'Processing...',
    this.messages = const ['Please wait...', 'Still working...', 'Almost there...'],
  });

  @override
  State<ProcessingOverlay> createState() => _ProcessingOverlayState();
}

class _ProcessingOverlayState extends State<ProcessingOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  int _messageIndex = 0;
  Timer? _messageTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  @override
  void didUpdateWidget(ProcessingOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible && !oldWidget.isVisible) {
      _startMessageCycle();
    } else if (!widget.isVisible && oldWidget.isVisible) {
      _stopMessageCycle();
    }
  }

  void _startMessageCycle() {
    _messageIndex = 0;
    _messageTimer?.cancel();
    _messageTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) return;
      setState(() {
        _messageIndex = (_messageIndex + 1) % widget.messages.length;
      });
    });
  }

  void _stopMessageCycle() {
    _messageTimer?.cancel();
    _messageTimer = null;
  }

  @override
  void dispose() {
    _controller.dispose();
    _messageTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.isVisible)
          Container(
            color: Colors.black.withValues(alpha: 0.7),
            child: Center(
              child: Card(
                elevation: 12,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RotationTransition(
                        turns: _controller,
                        child: const Icon(
                          Icons.sync,
                          size: 48,
                          color: Color(0xFFE53935),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          widget.messages.isNotEmpty 
                              ? widget.messages[_messageIndex] 
                              : 'Please wait...',
                          key: ValueKey(_messageIndex),
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
