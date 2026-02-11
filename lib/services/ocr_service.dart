import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class OcrService {
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer _textRecognizer = TextRecognizer();

  Future<Map<String, dynamic>> scanReceipt() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.camera);
      if (image == null) return {};

      final inputImage = InputImage.fromFilePath(image.path);
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
      
      String fullText = recognizedText.text;
      
      // Debug: Print text to console
      print("OCR Scanned Text:\n$fullText");

      final priceInfo = _extractPriceInfo(fullText);

      return {
        'price': priceInfo['price'],
        'currency': priceInfo['currency'],
        'date': _extractDate(fullText),
      };
    } catch (e) {
      print("OCR Error: $e");
      return {};
    }
  }

  // Returns a map with 'price' (double) and 'currency' (String?)
  Map<String, dynamic> _extractPriceInfo(String text) {
    // 1. Look for explicit currency symbols first
    // Group 1: Symbols ($, €, £, ₹)
    // Group 2: Text codes (Rs, INR)
    // Group 3: The Amount
    final RegExp currencyRegex = RegExp(r'(?:([\$\€\£\₹])|(Rs\.?|INR))\s?(\d+\.\d{2})', caseSensitive: false);
    final currencyMatch = currencyRegex.firstMatch(text);
    
    if (currencyMatch != null) {
      String? symbol = currencyMatch.group(1);
      // If it matched Rs/INR (Group 2), normalize to ₹
      if (symbol == null && currencyMatch.group(2) != null) {
        symbol = '₹';
      }
      
      return {
        'price': double.tryParse(currencyMatch.group(3) ?? ''),
        'currency': symbol, 
      };
    }

    // 2. Fallback: Look for any number with 2 decimal places
    final RegExp pricePattern = RegExp(r'\b\d+\.\d{2}\b');
    final matches = pricePattern.allMatches(text);
    
    List<double> foundPrices = [];
    for (var match in matches) {
      String? numStr = match.group(0);
      if (numStr != null) {
        foundPrices.add(double.parse(numStr));
      }
    }

    if (foundPrices.isNotEmpty) {
      // Return the largest value found
      foundPrices.sort();
      return {
        'price': foundPrices.last,
        'currency': null, // No currency found, UI will use default
      };
    }

    return {'price': null, 'currency': null};
  }

  DateTime? _extractDate(String text) {
    String upperText = text.toUpperCase();
    List<DateTime> foundDates = [];

    // --- STRATEGY 1: Look for Month Names (e.g., 25 OCT 2025) ---
    final RegExp textMonthRegex = RegExp(
      r'(\d{1,2})?\s*[-/.]?\s*(JAN|FEB|MAR|APR|MAY|JUN|JUL|AUG|SEP|OCT|NOV|DEC)[A-Z]*\s*[-/.]?\s*(\d{2,4})'
    );
    
    for (final match in textMonthRegex.allMatches(upperText)) {
      try {
        int day = int.tryParse(match.group(1) ?? '1') ?? 1;
        String monthStr = match.group(2)!;
        int year = int.parse(match.group(3)!);
        
        if (year < 100) year += 2000; // Fix 2-digit years
        
        int month = _getMonthIndex(monthStr);
        final date = DateTime(year, month, day);
        if (_isValidDate(date)) foundDates.add(date);
      } catch (e) {
        // ignore errors
      }
    }

    // --- STRATEGY 2: Numerical Formats (YYYY-MM-DD, DD/MM/YYYY) ---
    final RegExp numericDateRegex = RegExp(
      r'(\d{4})[-/.](\d{2})[-/.](\d{2})|(\d{1,2})[-/.](\d{1,2})[-/.](\d{2,4})|(\d{1,2})[-/.](\d{4})'
    );

    for (final match in numericDateRegex.allMatches(text)) {
      try {
        DateTime? parsedDate;
        
        if (match.group(1) != null) {
          // YYYY-MM-DD
          parsedDate = DateTime(
            int.parse(match.group(1)!), 
            int.parse(match.group(2)!), 
            int.parse(match.group(3)!)
          );
        } else if (match.group(4) != null) {
          // DD-MM-YYYY or MM-DD-YYYY
          int p1 = int.parse(match.group(4)!);
          int p2 = int.parse(match.group(5)!);
          int year = int.parse(match.group(6)!);
          if (year < 100) year += 2000;

          // Ambiguity Check: Assume DD/MM/YYYY first. 
          // If 2nd number > 12, it must be the day, so 1st is month.
          if (p2 > 12 && p1 <= 12) {
             parsedDate = DateTime(year, p1, p2); // MM/DD/YYYY
          } else {
             parsedDate = DateTime(year, p2, p1); // DD/MM/YYYY (Default)
          }
        } else if (match.group(7) != null) {
          // MM/YYYY -> Default to 1st of month
          parsedDate = DateTime(
            int.parse(match.group(8)!), 
            int.parse(match.group(7)!), 
            1
          );
        }

        if (parsedDate != null && _isValidDate(parsedDate)) {
          foundDates.add(parsedDate);
        }
      } catch (e) {
        // ignore
      }
    }

    if (foundDates.isEmpty) return null;

    // --- LOGIC: PICK THE BEST DATE ---
    
    // 1. Sort dates chronologically (Oldest -> Newest)
    foundDates.sort();

    // 2. Filter for Future Dates (as requested)
    // We allow "Today" by subtracting 1 day from now.
    final now = DateTime.now();
    final futureDates = foundDates.where((d) => d.isAfter(now.subtract(const Duration(days: 1)))).toList();

    // 3. If future dates exist, return the LATEST one. 
    // This is safe because Exp Date is always > Mfg Date.
    if (futureDates.isNotEmpty) {
      return futureDates.last;
    }

    // 4. If ONLY past dates exist (Item is expired), still return the LATEST one.
    return foundDates.last;
  }

  bool _isValidDate(DateTime date) {
    return date.year >= 2000 && date.year <= 2050;
  }

  int _getMonthIndex(String monthAbbr) {
    const months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    return months.indexOf(monthAbbr) + 1;
  }
  
  void dispose() {
    _textRecognizer.close();
  }
}