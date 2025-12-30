// lib/screens/face_recognition_screen.dart
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image/image.dart' as img;

class FaceRecognitionScreen extends StatefulWidget {
  const FaceRecognitionScreen({super.key});

  @override
  State<FaceRecognitionScreen> createState() => _FaceRecognitionScreenState();
}

class _FaceRecognitionScreenState extends State<FaceRecognitionScreen> {
  CameraController? _cameraController;
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableContours: true,
      enableClassification: true,
    ),
  );
  final FlutterTts _flutterTts = FlutterTts();

  bool _isDetecting = false;
  bool _isCameraInitialized = false;
  Timer? _detectionTimer;

  String _statusMessage = 'Point camera at a person\'s face';
  String _recognizedName = '';
  String _recognizedRelation = '';

  File? _capturedImage;

  @override
  void initState() {
    super.initState();
    _initializeTts();
    _initializeCamera();
  }

  Future<void> _initializeTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      setState(() => _statusMessage = 'No camera found');
      return;
    }

    final frontCamera = cameras.firstWhere(
      (cam) => cam.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    _cameraController = CameraController(
      frontCamera,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await _cameraController!.initialize();
    setState(() => _isCameraInitialized = true);

    _startFaceDetection();
  }

  void _startFaceDetection() {
    _detectionTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (_isCameraInitialized && !_isDetecting) {
        _detectFace();
      }
    });
  }

  Future<void> _detectFace() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    _isDetecting = true;

    try {
      final picture = await _cameraController!.takePicture();
      _capturedImage = File(picture.path);
      final inputImage = InputImage.fromFilePath(picture.path);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isNotEmpty) {
        setState(() => _statusMessage = 'Face detected! Identifying...');
        await _recognizeFace(faces.first);
      } else {
        setState(() {
          _statusMessage = 'No face detected. Try again.';
          _recognizedName = '';
          _recognizedRelation = '';
        });
      }
    } catch (e) {
      setState(() => _statusMessage = 'Error: $e');
    }

    _isDetecting = false;
  }

  Future<void> _recognizeFace(Face face) async {
    if (_capturedImage == null) return;

    final embedding = await _extractEmbedding(_capturedImage!, face);

    final match = _findBestMatch(embedding);
    if (match != null) {
      setState(() {
        _recognizedName = match['name'] ?? 'Unknown';
        _recognizedRelation = match['relationship'] ?? '';
        _statusMessage = 'Person identified!';
      });

      String speech = 'This is $_recognizedName';
      if (_recognizedRelation.isNotEmpty) speech += ', $_recognizedRelation';
      await _flutterTts.speak(speech);
    } else {
      setState(() {
        _statusMessage = 'Face not recognized';
        _recognizedName = '';
        _recognizedRelation = '';
      });
    }
  }

  // Dummy embedding function (no TFLite, just returns a fixed-length zero list)
  Future<List<double>> _extractEmbedding(File imageFile, Face face) async {
    // Crop face if needed (kept for future use)
    await _cropFace(imageFile, face);
    // Return dummy embedding
    return List<double>.filled(192, 0.0);
  }

  Future<img.Image?> _cropFace(File imageFile, Face face) async {
    final bytes = await imageFile.readAsBytes();
    final original = img.decodeImage(bytes);
    if (original == null) return null;

    final rect = face.boundingBox;
    int x = rect.left.toInt().clamp(0, original.width - 1);
    int y = rect.top.toInt().clamp(0, original.height - 1);
    int w = rect.width.toInt().clamp(0, original.width - x);
    int h = rect.height.toInt().clamp(0, original.height - y);

    return img.copyCrop(original, x: x, y: y, width: w, height: h);
  }

  Map<String, dynamic>? _findBestMatch(List<double> embedding) {
    final box = Hive.box('facesBox');
    double bestScore = -1.0;
    Map<String, dynamic>? bestMatch;

    for (var face in box.values) {
      final stored = List<double>.from(face['embedding']);
      final score = _cosineSimilarity(embedding, stored);
      if (score > bestScore) {
        bestScore = score;
        bestMatch = Map<String, dynamic>.from(face);
      }
    }

    return bestScore >= 0.8 ? bestMatch : null;
  }

  double _cosineSimilarity(List<double> a, List<double> b) {
    double dot = 0.0, normA = 0.0, normB = 0.0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    return dot == 0.0 ? 0.0 : dot / (sqrt(normA) * sqrt(normB));
  }

  @override
  void dispose() {
    _detectionTimer?.cancel();
    _cameraController?.dispose();
    _faceDetector.close();
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: const Text('Identify Person')),
      body: Stack(
        children: [
          if (_isCameraInitialized && _cameraController != null)
            CameraPreview(_cameraController!)
          else
            const Center(child: CircularProgressIndicator(color: Colors.white)),

          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _statusMessage,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isDetecting ? null : _detectFace,
        child: _isDetecting
            ? const CircularProgressIndicator(color: Colors.white)
            : const Icon(Icons.search),
      ),
    );
  }
}
