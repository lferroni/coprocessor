#include <iostream>
#include <vector>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <string>
#include "coprocessor.hpp"

// Cantidad de pruebas aleatorias (ajustable para velocidad de co-simulación)
static const int NUM_RANDOM_TESTS = 20;

// Valor máximo positivo para ap_int<BITSIZE> (ej. 32767 para 16 bits)
static const int64_t MAX_POS_VAL = (1LL << (BITSIZE - 1)) - 1;

// Raíz cuadrada entera exacta: floor(sqrt(n)) sin errores de precisión flotante
static int64_t exact_isqrt(uint64_t n) {
    if (n == 0) return 0;
    uint64_t r = static_cast<uint64_t>(std::sqrt(static_cast<double>(n)));
    while ((r + 1) * (r + 1) <= n) ++r;
    while (r * r > n) --r;
    if (n - r * r > r) ++r; // redondeo half-up: equivalente a (r + 0.5)^2 <= n
    return static_cast<int64_t>(r);
}

// Modelo de referencia (Golden Model) en software
static int64_t golden_model(const std::vector<int64_t>& x,
                            const std::vector<int64_t>& y,
                            int op_code) {
    int64_t acc = 0;
    for (int i = 0; i < N; ++i) {
        if (op_code == 7) {
            int64_t diff = x[i] - y[i];
            acc += diff * diff;
        } else if (op_code == 8) {
            acc += x[i] * y[i];
        }
    }
    if (op_code == 7) {
        return exact_isqrt(static_cast<uint64_t>(acc));
    }
    return acc;
}

// Carga completa de los vectores X e Y en el DUT verificando retorno == 0
static int load_vectors(const std::vector<int64_t>& x,
                        const std::vector<int64_t>& y) {
    int errors = 0;
    for (int i = 0; i < N; ++i) {
        res_data_t ret_x = coprocessor_main(true, false, i, (data_t)x[i], (data_t)0, 0);
        if (ret_x != 0) {
            std::cout << "[ERROR] writeX en addr=" << i
                      << " devolvio " << ret_x.to_int64() << " (esperado 0)\n";
            errors++;
        }
        res_data_t ret_y = coprocessor_main(false, true, i, (data_t)0, (data_t)y[i], 0);
        if (ret_y != 0) {
            std::cout << "[ERROR] writeY en addr=" << i
                      << " devolvio " << ret_y.to_int64() << " (esperado 0)\n";
            errors++;
        }
    }
    return errors;
}

// Ejecuta una operación y compara DUT vs Golden Model
static int check_op(const std::string& test_name,
                    const std::vector<int64_t>& x,
                    const std::vector<int64_t>& y,
                    int op_code) {
    int64_t expected = golden_model(x, y, op_code);
    res_data_t hw_res = coprocessor_main(false, false, 0, 0, 0, op_code);
    int64_t got = hw_res.to_int64();

    if (got != expected) {
        std::cout << "[FAIL] " << test_name << " (op_code=" << op_code << "): "
                  << "esperado=" << expected << ", obtenido=" << got << "\n";
        return 1;
    }
    return 0;
}

// Carga los vectores y prueba tanto Euclidiana (7) como Producto Punto (8)
static int run_pair_test(const std::string& test_name,
                         const std::vector<int64_t>& x,
                         const std::vector<int64_t>& y) {
    int errors = 0;
    errors += load_vectors(x, y);
    errors += check_op(test_name + " [EUC]", x, y, 7);
    errors += check_op(test_name + " [DOT]", x, y, 8);
    return errors;
}

int main() {
    int total_errors = 0;
    std::vector<int64_t> x(N, 0);
    std::vector<int64_t> y(N, 0);

    std::cout << "=== Iniciando Testbench (N=" << N
              << ", BITSIZE=" << BITSIZE
              << ", MAX_POS_VAL=" << MAX_POS_VAL << ") ===\n";

    // 1. Todo ceros
    total_errors += run_pair_test("All Zeros", x, y);

    // 2. Vectores idénticos (distancia euclidiana debe ser 0)
    for (int i = 0; i < N; ++i) {
        x[i] = (i * 137) % (MAX_POS_VAL + 1);
        y[i] = x[i];
    }
    total_errors += run_pair_test("Identical Vectors", x, y);

    // 3. Vectores ortogonales (producto punto debe ser 0)
    for (int i = 0; i < N; ++i) {
        x[i] = (i % 2 == 0) ? ((i + 10) % (MAX_POS_VAL + 1)) : 0;
        y[i] = (i % 2 == 1) ? ((i + 20) % (MAX_POS_VAL + 1)) : 0;
    }
    total_errors += run_pair_test("Orthogonal Vectors", x, y);

    // 4. Caso pitagórico exacto: sqrt(3^2 + 4^2) = 5
    std::fill(x.begin(), x.end(), 0);
    std::fill(y.begin(), y.end(), 0);
    if (N >= 2) {
        x[0] = 3; y[0] = 0;
        x[1] = 0; y[1] = 4; // prueba también diff negativo (-4)
    }
    total_errors += run_pair_test("Pythagorean 3-4-5", x, y);

    // 5. Diferencia constante en todos los elementos (para N=64: sqrt(64*100^2) = 800)
    std::fill(x.begin(), x.end(), 250);
    std::fill(y.begin(), y.end(), 150);
    total_errors += run_pair_test("Constant Diff", x, y);

    // 6. Estrés máximo de producto punto (peor caso de ancho de bits)
    std::fill(x.begin(), x.end(), MAX_POS_VAL);
    std::fill(y.begin(), y.end(), MAX_POS_VAL);
    total_errors += run_pair_test("Max Dot Product", x, y);

    // 7. Estrés máximo de distancia euclidiana (x = MAX, y = 0)
    std::fill(x.begin(), x.end(), MAX_POS_VAL);
    std::fill(y.begin(), y.end(), 0);
    total_errors += run_pair_test("Max Euclidean (X=MAX, Y=0)", x, y);

    // 8. Estrés máximo de distancia euclidiana con diff negativo (x = 0, y = MAX)
    std::fill(x.begin(), x.end(), 0);
    std::fill(y.begin(), y.end(), MAX_POS_VAL);
    total_errors += run_pair_test("Max Euclidean Neg Diff (X=0, Y=MAX)", x, y);

   // 9. Persistencia de memoria static (modificar solo 1 posición de X y 1 de Y)
    x[0] = MAX_POS_VAL / 2;
    coprocessor_main(true, false, 0, (data_t)x[0], (data_t)0, 0);
    y[N - 1] = MAX_POS_VAL / 3;
    coprocessor_main(false, true, N - 1, (data_t)0, (data_t)y[N - 1], 0);
    total_errors += check_op("Static Persistence [EUC]", x, y, 7);
    total_errors += check_op("Static Persistence [DOT]", x, y, 8);

    // 10. Prioridad de writeX sobre writeY cuando ambos son true
    x[1] = MAX_POS_VAL / 4;
    data_t dummy_y = (data_t)(MAX_POS_VAL / 5);
    res_data_t prio_ret = coprocessor_main(true, true, 1, (data_t)x[1], dummy_y, 8);
    if (prio_ret != 0) {
        std::cout << "[FAIL] Priority writeX&&writeY devolvio "
                  << prio_ret.to_int64() << " (esperado 0)\n";
        total_errors++;
    }
    total_errors += check_op("Priority writeX>writeY [DOT]", x, y, 8);
    total_errors += check_op("Priority writeX>writeY [EUC]", x, y, 7);

    // 11. op_code inválidos (deben retornar 0 y no alterar la memoria)
    total_errors += check_op("Invalid OpCode 0", x, y, 0);
    total_errors += check_op("Invalid OpCode 99", x, y, 99);
    // Verificar que los datos siguen intactos después de op_codes inválidos
    total_errors += check_op("Post-Invalid OpCode Integrity [DOT]", x, y, 8);

    // 12. Pruebas aleatorias con semilla fija
    std::srand(42);
    for (int t = 0; t < NUM_RANDOM_TESTS; ++t) {
        for (int i = 0; i < N; ++i) {
            x[i] = std::rand() % (MAX_POS_VAL + 1);
            y[i] = std::rand() % (MAX_POS_VAL + 1);
        }
        total_errors += run_pair_test("Random Test #" + std::to_string(t), x, y);
    }

    if (total_errors == 0) {
        std::cout << "=== TODOS LOS TESTS PASARON CORRECTAMENTE (0 errores) ===\n";
        return 0;
    } else {
        std::cout << "=== TESTBENCH FALLO CON " << total_errors << " ERRORES ===\n";
        return 1;
    }
}