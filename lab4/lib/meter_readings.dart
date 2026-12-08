/// Облік показань лічильників комунальних послуг.
///
/// Публічний API пакета: модель предметної області, сховища, серіалізація
/// JSON, імпорт CSV, клієнт курсів валют НБУ, командний рядок і HTTP-сервіс.
/// Реалізація лежить у `lib/src/` і напряму не імпортується.
library;

export 'src/cli/cli.dart';
export 'src/model/assessment.dart';
export 'src/model/dated.dart';
export 'src/model/exchange_rate.dart';
export 'src/model/extensions.dart';
export 'src/model/identifiable.dart';
export 'src/model/meter.dart';
export 'src/model/meter_reading.dart';
export 'src/model/parsing.dart';
export 'src/model/payment.dart';
export 'src/model/sample_data.dart';
export 'src/model/service_type.dart';
export 'src/model/tariff.dart';
export 'src/net/exchange_rates_client.dart';
export 'src/report/report.dart';
export 'src/server/api.dart';
export 'src/storage/async_repository.dart';
export 'src/storage/csv_importer.dart';
export 'src/storage/json_file_store.dart';
export 'src/storage/repository.dart';
export 'src/storage/repository_event.dart';
