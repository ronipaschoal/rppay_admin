import 'package:flutter_bloc/flutter_bloc.dart';
import 'simulator_state.dart';

/// Controla quando o simulador recarrega o app.
class SimulatorCubit extends Cubit<SimulatorState> {
  SimulatorCubit() : super(const SimulatorState());

  void reload() => emit(SimulatorState(version: state.version + 1));
}
