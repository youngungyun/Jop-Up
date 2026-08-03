import '../models/ocr_result.dart';
import '../models/picked_certificate_file.dart';

abstract interface class OcrRepository {
  Future<OcrResult> recognize(PickedCertificateFile file);
}
