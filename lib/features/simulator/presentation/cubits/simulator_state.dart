import 'package:equatable/equatable.dart';

/// [version] muda a cada toque em "Recarregar": o simulador recria o app
/// quando ela muda, e o app recarrega os menus da API.
class SimulatorState extends Equatable {
  final int version;

  const SimulatorState({this.version = 0});

  @override
  List<Object?> get props => [version];
}
