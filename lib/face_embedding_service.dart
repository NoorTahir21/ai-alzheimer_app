import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

class FaceEmbeddingService {
  static const int inputSize = 112;
  static const int embeddingSize = 192;

//   late Interpreter _interpreter;

//   Future<void> loadModel() async {
//     _interpreter = await Interpreter.fromAsset(
//       'assets/models/mobilefacenet.tflite',
//     );
//   }

  List<double> getEmbedding(File imageFile) {
    final imageBytes = imageFile.readAsBytesSync();
    img.Image image = img.decodeImage(imageBytes)!;

    // Resize
    img.Image resized = img.copyResize(
      image,
      width: inputSize,
      height: inputSize,
    );

    // Normalize [-1, 1]
    final Float32List input = Float32List(inputSize * inputSize * 3);
    int index = 0;
    for (int y = 0; y < inputSize; y++) {
      for (int x = 0; x < inputSize; x++) {
        final pixel = resized.getPixel(x, y);
        input[index++] = (pixel.r / 127.5) - 1.0;
        input[index++] = (pixel.g / 127.5) - 1.0;
        input[index++] = (pixel.b / 127.5) - 1.0;
      }
    }

    final output = List.generate(
      1,
      (_) => List.filled(embeddingSize, 0.0),
    );

    _interpreter.run(
      input.reshape([1, inputSize, inputSize, 3]),
      output,
    );

    return output[0];
  }
}
