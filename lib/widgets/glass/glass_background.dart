import 'dart:ui';
import 'package:flutter/material.dart';

/// A reusable background that renders smooth glowing gradient bubbles/orbs 
/// with glassmorphic dark theme colors (#0A192F, #039BE5, #81D4FA).
class GlassBackground extends StatefulWidget {
  final Widget child;
  const GlassBackground({super.key, required this.child});

  @override
  State<GlassBackground> createState() => _GlassBackgroundState();
}

class _GlassBackgroundState extends State<GlassBackground> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color darkBackground = Color(0xFF0A192F);
    const Color primaryBlue = Color(0xFF0288D1);
    const Color cerulean = Color(0xFF039BE5);
    const Color lightAzure = Color(0xFF81D4FA);

    return Scaffold(
      backgroundColor: darkBackground,
      body: Stack(
        children: [
          // Background solid dark navy
          Positioned.fill(
            child: Container(color: darkBackground),
          ),

          // Animated Glowing Orbs/Bubbles
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final val = _controller.value;
              return Stack(
                children: [
                  // Top-Left Glowing Azure Orb
                  Positioned(
                    top: -60 + (val * 40),
                    left: -40 + (val * 30),
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            lightAzure.withValues(alpha: 0.4),
                            cerulean.withValues(alpha: 0.15),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Center-Right Glowing Primary Blue Orb
                  Positioned(
                    top: MediaQuery.of(context).size.height * 0.35 + (val * -30),
                    right: -70 + (val * 20),
                    child: Container(
                      width: 320,
                      height: 320,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            cerulean.withValues(alpha: 0.35),
                            primaryBlue.withValues(alpha: 0.2),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Bottom-Left Floating Glow Orb
                  Positioned(
                    bottom: -50 + (val * 40),
                    left: -30 + (val * -20),
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            lightAzure.withValues(alpha: 0.3),
                            const Color(0xFF01579B).withValues(alpha: 0.25),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // Optional subtle blur layer over background orbs to soften lights
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: const SizedBox.expand(),
            ),
          ),

          // Foreground main UI content
          SafeArea(child: widget.child),
        ],
      ),
    );
  }
}
