import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:microtrace/shared/models/microscopy_image.dart';
import 'package:microtrace/shared/models/module_info.dart';
import 'package:microtrace/shared/models/quality_metrics.dart';
import 'package:microtrace/shared/services/litert_inference_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LiteRtInferenceService', () {
    test('preprocessImageBytes outputs 224x224x3 float32 tensor in [0, 1]', () {
      final sample = img.Image(width: 400, height: 300);
      img.fill(sample, color: img.ColorRgb8(255, 128, 0));
      final encoded = Uint8List.fromList(img.encodePng(sample));

      final tensor = LiteRtInferenceService.preprocessImageBytes(encoded);
      expect(tensor.length, 224 * 224 * 3);
      expect(tensor[0], closeTo(1.0, 1e-4));
      expect(tensor[1], closeTo(128 / 255.0, 1e-4));
      expect(tensor[2], closeTo(0.0, 1e-4));
      for (final v in tensor) {
        expect(v, inInclusiveRange(0.0, 1.0));
      }
    });

    test('decodePredictions applies stable softmax and sorts descending', () {
      final preds = LiteRtInferenceService.decodePredictions([
        0.5,
        1.2,
        -0.4,
        0.1,
        3.0,
      ]);

      expect(preds.length, 5);
      expect(preds.first.classId, 'H6');
      expect(preds.last.classId, 'H3');
      final sum = preds.fold<double>(0.0, (s, p) => s + p.confidence);
      expect(sum, closeTo(1.0, 1e-6));
    });

    test(
      'executes end-to-end via mocked LiteRT channel with checksum verified',
      () async {
        const channel = MethodChannel('com.microtrace.microtrace/litert');
        String? receivedAsset;
        String? receivedSha;
        Float32List? receivedFloats;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              expect(call.method, 'runInference');
              final args = Map<String, dynamic>.from(call.arguments as Map);
              receivedAsset = args['assetPath'] as String?;
              receivedSha = args['expectedSha256'] as String?;
              receivedFloats = args['inputFloats'] as Float32List?;
              return <String, dynamic>{
                'logits': [3.4, 0.8, 0.1, -0.5, -1.0],
                'inferenceMs': 11,
                'delegate': 'GPU',
                'sha256': receivedSha,
              };
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null);
        });

        final service = LiteRtInferenceService();
        final image = MicroscopyImage(
          id: 'img_test_01',
          sessionId: 'sess_test_01',
          fieldIndex: 1,
          assetPath: 'assets/sample_images/microscopy_aspergillus.png',
          capturedAt: DateTime(2026, 12, 8),
          qualityMetrics: QualityMetrics.nominal(),
        );
        const module = ModuleInfo(
          id: 'module_mycology_v1',
          name: 'Mycology',
          category: 'Mycology',
          shortDescription: 'Test',
          fullDescription: 'Test',
          supportedSpecimens: ['KOH'],
          supportedTask: 'Classification',
          isInstalled: true,
          isAvailable: true,
          version: '0.2.0',
          recommendedMagnification: '40x',
          datasetReference: 'DeFungi',
          license: 'CC BY 4.0',
        );

        final run = await service.runInference(
          image: image,
          module: module,
          onProgress: (_, _) {},
        );

        expect(receivedAsset, LiteRtInferenceService.modelAssetPath);
        expect(receivedSha, LiteRtInferenceService.expectedModelSha256);
        expect(receivedFloats?.length, 224 * 224 * 3);
        expect(run.topPrediction.classId, 'H1');
        expect(run.isSimulated, isFalse);
        expect(run.processingMs, 11);
        expect(run.modelVersion, LiteRtInferenceService.modelVersion);
      },
    );
  });
}
