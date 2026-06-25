import 'dart:io';
import 'dart:typed_data';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class FabricPrediction {
  final String label;
  final double confidence;
  final List<LabelScore> allScores;

  const FabricPrediction({
    required this.label,
    required this.confidence,
    required this.allScores,
  });
}

class LabelScore {
  final String label;
  final double score;
  const LabelScore(this.label, this.score);
}

class FabricClassifier {
  static const List<String> _labels = [
    'Defect Free',
    'Hole',
    'Lines',
    'Stain',
    'Teared',
  ];

  static const int _inputSize = 224;

  Interpreter? _interpreter;

  Future<void> loadModel() async {
    try {
      print('⏳ Loading model...');
      final opts = InterpreterOptions()..threads = 2;
      _interpreter = await Interpreter.fromAsset(
  'assets/fabric_model.tflite',
  options: opts,
);
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      print('✅ Model loaded! Input: $inputShape  Output: $outputShape');
    } catch (e, stack) {
      print('❌ Model load FAILED: $e');
      print('$stack');
      rethrow;
    }
  }

  bool get isLoaded => _interpreter != null;

  Future<FabricPrediction> predict(File imageFile) async {
    if (_interpreter == null) throw Exception('Model not loaded');

    print('▶ Decoding image: ${imageFile.path}');
    final bytes = await imageFile.readAsBytes();
    img.Image? decoded = img.decodeImage(bytes);
    if (decoded == null) throw Exception('Could not decode image');

    if (decoded.numChannels != 3) {
      decoded = decoded.convert(numChannels: 3);
    }

    final resized = img.copyResize(
      decoded,
      width: _inputSize,
      height: _inputSize,
      interpolation: img.Interpolation.linear,
    );
    print('▶ Image resized to ${resized.width}x${resized.height}');

    final flat = _toFloat32(resized);
    final inputBuffer = flat.reshape([1, _inputSize, _inputSize, 3]);
    final outputBuffer =
        List.generate(1, (_) => List.filled(_labels.length, 0.0));

    print('▶ Running inference...');
    _interpreter!.run(inputBuffer, outputBuffer);
    print('✅ Inference done! Scores: ${outputBuffer[0]}');

    final scores = List<double>.from(outputBuffer[0]);

    int topIdx = 0;
    for (int i = 1; i < scores.length; i++) {
      if (scores[i] > scores[topIdx]) topIdx = i;
    }

    final allScores = List.generate(
      _labels.length,
      (i) => LabelScore(_labels[i], scores[i]),
    )..sort((a, b) => b.score.compareTo(a.score));

    return FabricPrediction(
      label: _labels[topIdx],
      confidence: scores[topIdx],
      allScores: allScores,
    );
  }

  Float32List _toFloat32(img.Image image) {
    final buffer = Float32List(_inputSize * _inputSize * 3);
    int idx = 0;
    for (int y = 0; y < _inputSize; y++) {
      for (int x = 0; x < _inputSize; x++) {
        final pixel = image.getPixel(x, y);
        buffer[idx++] = pixel.r.toDouble();
        buffer[idx++] = pixel.g.toDouble();
        buffer[idx++] = pixel.b.toDouble();
      }
    }
    return buffer;
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}