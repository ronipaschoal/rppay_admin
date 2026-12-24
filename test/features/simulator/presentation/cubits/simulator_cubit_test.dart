import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay_admin/features/simulator/presentation/cubits/simulator_cubit.dart';
import 'package:rppay_admin/features/simulator/presentation/cubits/simulator_state.dart';

void main() {
  group('SimulatorCubit', () {
    test('começa na versão 0', () {
      expect(SimulatorCubit().state, const SimulatorState());
    });

    blocTest<SimulatorCubit, SimulatorState>(
      'reload avança a versão a cada chamada',
      build: SimulatorCubit.new,
      act: (cubit) => cubit
        ..reload()
        ..reload(),
      expect: () => const [
        SimulatorState(version: 1),
        SimulatorState(version: 2),
      ],
    );
  });
}
