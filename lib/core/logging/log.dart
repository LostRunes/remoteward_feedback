import 'package:logger/logger.dart';

/// App-wide logger. Use this instead of `print`.
final Logger log = Logger(printer: PrettyPrinter(methodCount: 0));
