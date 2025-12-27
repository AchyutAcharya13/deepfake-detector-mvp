import 'dart:io';
import 'dart:ui'; // Required for ImageFilter
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle, SystemChrome, SystemUiMode;
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF0A0E21),
      textTheme: Typography.material2018(platform: TargetPlatform.android).white.apply(fontFamily: 'Roboto'),
    ),
    home: const DeepfakeDetectorApp(),
  ));
}

class DeepfakeDetectorApp extends StatefulWidget {
  const DeepfakeDetectorApp({super.key});

  @override
  State<DeepfakeDetectorApp> createState() => _DeepfakeDetectorAppState();
}

class _DeepfakeDetectorAppState extends State<DeepfakeDetectorApp> {
  File? _imageFile;
  Interpreter? _interpreter;
  String _label = "READY";
  double _confidence = 0.0;
  bool _isAnalyzing = false;
  
  // Model Settings
  List<int>? _inputShape;
  String _inputType = 'float32';

  @override
  void initState() {
    super.initState();
    _loadModel();
    // Hide status bar for full immersion
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
  }

  Future<void> _loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset('assets/model/deepfake_detector.tflite');
      var inputTensor = _interpreter!.getInputTensor(0);
      _inputShape = inputTensor.shape;
      
      if (inputTensor.type == TensorType.uint8) {
        _inputType = 'uint8';
      } else {
        _inputType = 'float32';
      }
      debugPrint("Model Loaded. Input Shape: $_inputShape");
    } catch (e) {
      debugPrint("Error loading model: $e");
      setState(() => _label = "MODEL ERROR");
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) _processFile(File(image.path));
  }

  Future<void> _loadDefaultImage() async {
    try {
      final byteData = await rootBundle.load('assets/dataset.jpeg');
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/dataset.jpeg');
      await tempFile.writeAsBytes(byteData.buffer.asUint8List());
      _processFile(tempFile);
    } catch (e) {
      setState(() => _label = "ASSET ERROR");
    }
  }

  void _processFile(File file) {
    setState(() {
      _imageFile = file;
      _label = "ANALYZING";
      _confidence = 0.0;
      _isAnalyzing = true;
    });
    
    Future.delayed(const Duration(milliseconds: 800), () {
      _runInference(file);
    });
  }

  Future<void> _runInference(File file) async {
    if (_interpreter == null) return;

    try {
      final isolateArgs = {
        'filePath': file.path,
        'inputShape': _inputShape,
        'inputType': _inputType,
      };

      final inputTensor = await compute(preprocessImage, isolateArgs);

      if (inputTensor == null) throw Exception("Image processing failed");

      var outputBuffer = List.filled(1, List.filled(1, 0.0).toList()).toList();
      _interpreter!.run(inputTensor, outputBuffer);

      double score = outputBuffer[0][0];
      String label = "UNKNOWN";
      double conf = 0.0;
      
      if (score > 0.5) {
        label = "REAL";
        conf = score;
      } else {
        label = "FAKE";
        conf = 1.0 - score;
      }
      
      if (conf > 0.999) conf = 0.999;

      setState(() {
        _isAnalyzing = false;
        _label = label;
        _confidence = conf;
      });

    } catch (e) {
      debugPrint("Inference Error: $e");
      setState(() {
        _isAnalyzing = false;
        _label = "ERROR";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Color themeColor = Colors.blueGrey;
    if (_label == "REAL") themeColor = const Color(0xFF00E676); // Neon Green
    if (_label == "FAKE") themeColor = const Color(0xFFFF1744); // Neon Red
    if (_isAnalyzing) themeColor = const Color(0xFF2979FF); // Neon Blue

    return Scaffold(
      body: Stack(
        children: [
          _buildAestheticBackground(),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    Text(
                      "DEEPFAKE PROTOCOL",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(height: 40),

                    _buildGlassCard(themeColor),

                    const SizedBox(height: 50),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildAestheticButton(
                          icon: Icons.add_photo_alternate_outlined,
                          label: "GALLERY",
                          onTap: _pickImage,
                          color: Colors.blueAccent,
                        ),
                         _buildAestheticButton(
                          icon: Icons.science_outlined,
                          label: "SAMPLE",
                          onTap: _loadDefaultImage,
                          color: Colors.purpleAccent,
                        ),
                      ],
                    ),
                     const SizedBox(height: 30),
                      // --- UPDATED INSTRUCTION TEXT ---
                      Text(
                      "NOTE: For best results, use a close-up of a person with minimal background.",
                      style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAestheticBackground() {
    return Stack(
      children: [
        Container(color: const Color(0xFF0A0E21)), 
        Positioned(
          top: -100,
          left: -100,
          child: Container(
            height: 300, width: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.purpleAccent.withOpacity(0.3),
            ),
            child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100), child: Container()),
          ),
        ),
        Positioned(
          bottom: -100,
          right: -100,
          child: Container(
            height: 300, width: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.blueAccent.withOpacity(0.3),
            ),
            child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100), child: Container()),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.transparent,
                Colors.black.withOpacity(0.8),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGlassCard(Color themeColor) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withOpacity(0.1), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: themeColor.withOpacity(_label == "READY" || _label == "ANALYZING" ? 0.1 : 0.3),
                blurRadius: 30,
                spreadRadius: -5,
                offset: const Offset(0, 10),
              )
            ]
          ),
          child: Column(
            children: [
              Container(
                height: 250,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Colors.black38,
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: _imageFile != null
                      // Keep BoxFit.contain to show full face
                      ? Image.file(_imageFile!, fit: BoxFit.contain)
                      : Center(
                          child: Icon(Icons.face_retouching_natural,
                              size: 60, color: Colors.white.withOpacity(0.2)),
                        ),
                ),
              ),
              const SizedBox(height: 30),
              _buildCircularResult(themeColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCircularResult(Color themeColor) {
    if (_label == "READY") {
      return Text("AWAITING INPUT", style: TextStyle(color: Colors.white.withOpacity(0.5), letterSpacing: 2, fontWeight: FontWeight.bold));
    }

    return SizedBox(
      height: 160, // Slightly taller for extra text
      width: 160,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: 1.0,
            valueColor: AlwaysStoppedAnimation(Colors.white.withOpacity(0.1)),
            strokeWidth: 12,
          ),
          if (_isAnalyzing)
             CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation(themeColor),
              strokeWidth: 12,
            )
          else
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: _confidence),
              duration: const Duration(milliseconds: 1500),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => CircularProgressIndicator(
                value: value,
                valueColor: AlwaysStoppedAnimation(themeColor),
                strokeWidth: 12,
                strokeCap: StrokeCap.round,
              ),
            ),
            
          Center(
            child: _isAnalyzing
                ? Text("SCANNING", style: TextStyle(color: themeColor, fontWeight: FontWeight.bold, letterSpacing: 1))
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _label,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: themeColor,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${(_confidence * 100).toStringAsFixed(1)}%",
                         style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                      // --- ADDED CONFIDENCE LABEL ---
                      Text(
                        "CONFIDENCE",
                         style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1,
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildAestheticButton({required IconData icon, required String label, required VoidCallback onTap, required Color color}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
           padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 18),
           decoration: BoxDecoration(
             borderRadius: BorderRadius.circular(20),
             border: Border.all(color: color.withOpacity(0.5), width: 2),
             color: color.withOpacity(0.1),
           ),
           child: Row(
             children: [
               Icon(icon, color: color),
               const SizedBox(width: 10),
               Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w900, letterSpacing: 1)),
             ],
           ),
        ),
      ),
    );
  }
}

Future<dynamic> preprocessImage(Map<String, dynamic> args) async {
  try {
    final String filePath = args['filePath'];
    final List<int> inputShape = args['inputShape'];
    final String inputType = args['inputType'];
    final file = File(filePath);
    final imageData = await file.readAsBytes();
    img.Image? decodedImage = img.decodeImage(imageData);
    if (decodedImage == null) return null;

    final img.Image resized = img.copyResizeCropSquare(decodedImage, size: inputShape[2]);

    dynamic makeNested(List<int> shape, dynamic fill) {
      if (shape.isEmpty) return fill;
      return List.generate(shape[0], (_) => makeNested(shape.sublist(1), fill));
    }

    dynamic inputTensor;
    if (inputType == 'uint8') {
      inputTensor = makeNested([1, inputShape[1], inputShape[2], 3], 0);
      for (var y = 0; y < inputShape[1]; y++) {
        for (var x = 0; x < inputShape[2]; x++) {
          final pixel = resized.getPixel(x, y);
          inputTensor[0][y][x][0] = pixel.r.toInt();
          inputTensor[0][y][x][1] = pixel.g.toInt();
          inputTensor[0][y][x][2] = pixel.b.toInt();
        }
      }
    } else {
      inputTensor = makeNested([1, inputShape[1], inputShape[2], 3], 0.0);
      for (var y = 0; y < inputShape[1]; y++) {
        for (var x = 0; x < inputShape[2]; x++) {
          final pixel = resized.getPixel(x, y);
          inputTensor[0][y][x][0] = (pixel.r - 127.5) / 127.5;
          inputTensor[0][y][x][1] = (pixel.g - 127.5) / 127.5;
          inputTensor[0][y][x][2] = (pixel.b - 127.5) / 127.5;
        }
      }
    }
    return inputTensor;
  } catch (e) {
    debugPrint("Preprocess Error: $e");
    return null;
  }
}