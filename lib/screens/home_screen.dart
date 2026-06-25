import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/fabric_classifier.dart';
import '../widgets/result_card.dart';
import '../widgets/scan_overlay.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final FabricClassifier _classifier = FabricClassifier();
  final ImagePicker _picker = ImagePicker();

  File? _selectedImage;
  FabricPrediction? _prediction;
  bool _isLoading = false;
  bool _modelReady = false;
  String _statusMessage = 'Initializing model...';

  late AnimationController _pulseController;
  late AnimationController _slideController;
  late Animation<double> _pulseAnim;
  late Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _slideController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));

    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
        CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut));
    _slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
            CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      await _classifier.loadModel();
      if (mounted) {
        setState(() {
          _modelReady = true;
          _statusMessage = 'Model ready';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusMessage = 'Model load failed: $e');
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    if (!_modelReady) return;
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 95,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked == null) return;
      final file = File(picked.path);
      setState(() {
        _selectedImage = file;
        _prediction = null;
        _isLoading = true;
      });
      await _runInference(file);
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Could not load image: $e');
    }
  }

  Future<void> _runInference(File file) async {
    try {
      final result = await Future.microtask(() => _classifier.predict(file));
      if (mounted) {
        setState(() {
          _prediction = result;
          _isLoading = false;
        });
        _slideController.forward(from: 0);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Inference failed: $e');
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _reset() {
    setState(() {
      _selectedImage = null;
      _prediction = null;
    });
    _slideController.reset();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _slideController.dispose();
    _classifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cs.surface,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(cs),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    _buildImageArea(cs),
                    const SizedBox(height: 24),
                    _buildActionButtons(cs),
                    if (_isLoading) ...[
                      const SizedBox(height: 32),
                      _buildLoadingIndicator(cs),
                    ],
                    if (_prediction != null) ...[
                      const SizedBox(height: 28),
                      SlideTransition(
                        position: _slideAnim,
                        child: ResultCard(prediction: _prediction!),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: cs.primary.withOpacity(0.2), width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: LinearGradient(
                colors: [cs.primary, cs.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.texture, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'FABRIC INSPECTOR',
                style: TextStyle(
                  color: cs.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 3,
                ),
              ),
              Text(
                _modelReady ? '● SYSTEM ONLINE' : '○ LOADING...',
                style: TextStyle(
                  color: _modelReady
                      ? Colors.greenAccent
                      : Colors.orange,
                  fontSize: 10,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const Spacer(),
          if (_selectedImage != null)
            IconButton(
              onPressed: _reset,
              icon: Icon(Icons.refresh_rounded, color: cs.primary),
              tooltip: 'New scan',
            ),
        ],
      ),
    );
  }

  Widget _buildImageArea(ColorScheme cs) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: _selectedImage != null
          ? _buildPreview(cs)
          : _buildPlaceholder(cs),
    );
  }

  Widget _buildPreview(ColorScheme cs) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          Image.file(
            _selectedImage!,
            width: double.infinity,
            height: 280,
            fit: BoxFit.cover,
          ),
          if (_isLoading) const ScanOverlay(),
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(children: [
                Icon(Icons.analytics_outlined, color: cs.primary, size: 14),
                const SizedBox(width: 4),
                Text('ANALYZING',
                    style: TextStyle(
                        color: cs.primary,
                        fontSize: 11,
                        letterSpacing: 1.5)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder(ColorScheme cs) {
    return ScaleTransition(
      scale: _pulseAnim,
      child: Container(
        width: double.infinity,
        height: 280,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: cs.primary.withOpacity(0.3),
            width: 1.5,
          ),
          gradient: RadialGradient(
            colors: [
              cs.primary.withOpacity(0.05),
              Colors.transparent,
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.document_scanner_outlined,
                color: cs.primary.withOpacity(0.5), size: 64),
            const SizedBox(height: 16),
            Text(
              'SELECT A FABRIC IMAGE',
              style: TextStyle(
                color: cs.primary.withOpacity(0.6),
                letterSpacing: 2,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Camera or Gallery',
              style: TextStyle(
                color: cs.onSurface.withOpacity(0.3),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(ColorScheme cs) {
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            icon: Icons.camera_alt_rounded,
            label: 'CAMERA',
            onTap: _modelReady ? () => _pickImage(ImageSource.camera) : null,
            gradient: LinearGradient(
              colors: [cs.primary, cs.primary.withOpacity(0.7)],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _ActionButton(
            icon: Icons.photo_library_rounded,
            label: 'GALLERY',
            onTap: _modelReady ? () => _pickImage(ImageSource.gallery) : null,
            gradient: LinearGradient(
              colors: [cs.secondary, cs.secondary.withOpacity(0.7)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingIndicator(ColorScheme cs) {
    return Column(
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: cs.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'SCANNING FABRIC...',
          style: TextStyle(
            color: cs.primary,
            letterSpacing: 2,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Gradient gradient;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: onTap != null ? 1.0 : 0.4,
        duration: const Duration(milliseconds: 300),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: (gradient as LinearGradient)
                    .colors
                    .first
                    .withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}