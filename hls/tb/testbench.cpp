#include "adder_tree_main.hpp"
#include <iostream>
#include <random>
#include <cstdint>

#define NUM_TESTS 100

#define MAX_VAL ((1 << (BITSIZE-1)) - 1)
#define MIN_VAL (-(1 << (BITSIZE-1)))

// Reference implementation
res_data_t reference(data_t x[N], data_t y[N])
{
    int64_t sum = 0;

    for (int i = 0; i < N; i++) {
        sum += x[i].to_int64();
        sum += y[i].to_int64();
    }

    // Reproduce the expected output overflow
    return (res_data_t)sum;
}

// Load vectors into the internal memories
void load_vectors(data_t x[N], data_t y[N])
{
    for (int i = 0; i < N; i++) {

        // Write memory X
        coprocessor_main(true, false, i, x[i], 0);

        // Write memory Y
        coprocessor_main(false, true, i, 0, y[i]);
    }
}

// Execute computation and validate result
int check(data_t x[N], data_t y[N], const char *name)
{
    res_data_t expected = reference(x, y);

    res_data_t obtained =
        coprocessor_main(false, false, 0, 0, 0);

    if (obtained != expected) {
        std::cout << "FAIL: " << name
                  << " | Expected: " << expected
                  << " | Obtained: " << obtained
                  << std::endl;

        return 1;
    }

    return 0;
}

int main()
{
    data_t x[N];
    data_t y[N];

    int errors = 0;

    // TEST 1: Zero vectors
    for (int i = 0; i < N; i++) {
        x[i] = 0;
        y[i] = 0;
    }

    load_vectors(x, y);
    errors += check(x, y, "Zero vectors");


    // TEST 2: Positive constant vectors
    for (int i = 0; i < N; i++) {
        x[i] = 1;
        y[i] = 2;
    }

    load_vectors(x, y);
    errors += check(x, y, "Positive constants");


    // TEST 3: Negative constant vectors
    for (int i = 0; i < N; i++) {
        x[i] = -1;
        y[i] = -2;
    }

    load_vectors(x, y);
    errors += check(x, y, "Negative constants");


    // TEST 4: Positive and negative values
    for (int i = 0; i < N; i++) {
        x[i] = i;
        y[i] = -i;
    }

    load_vectors(x, y);
    errors += check(x, y, "Cancellation");


    // TEST 5: Maximum positive values
    for (int i = 0; i < N; i++) {
        x[i] = MAX_VAL;
        y[i] = MAX_VAL;
    }

    load_vectors(x, y);
    errors += check(x, y, "Positive overflow");


    // TEST 6: Minimum negative values
    for (int i = 0; i < N; i++) {
        x[i] = MIN_VAL;
        y[i] = MIN_VAL;
    }

    load_vectors(x, y);
    errors += check(x, y, "Negative overflow");


    // TEST 7: Maximum and minimum values
    for (int i = 0; i < N; i++) {
        x[i] = MAX_VAL;
        y[i] = MIN_VAL;
    }

    load_vectors(x, y);
    errors += check(x, y, "Mixed extreme values");


    // TEST 8: Update a single element of X
    x[N/2] = 17;

    adder_tree_main(true, false, N/2, x[N/2], 0);

    errors += check(x, y, "Partial update of X");


    // TEST 9: Update a single element of Y
    y[N/2] = -23;

    coprocessor_main(false, true, N/2, 0, y[N/2]);

    errors += check(x, y, "Partial update of Y");


    // TEST 10: Repeated computation without writing
    errors += check(x, y, "Repeated computation");


    // TEST 11: Simultaneous write requests
    // Memory X has priority over memory Y
    x[0] = 31;

    coprocessor_main(true, true, 0, x[0], 37);

    errors += check(x, y, "Write priority");


    // TEST 12: Random signed vectors
    std::mt19937 gen(12345);

    std::uniform_int_distribution<int> dist(
        MIN_VAL, MAX_VAL);

    for (int t = 0; t < NUM_TESTS; t++) {

        for (int i = 0; i < N; i++) {
            x[i] = dist(gen);
            y[i] = dist(gen);
        }

        load_vectors(x, y);
        errors += check(x, y, "Random vectors");
    }


    // Final report
    std::cout << "Total tests: " << NUM_TESTS + 11
              << std::endl;

    std::cout << "Total errors: " << errors
              << std::endl;

    if (errors == 0)
        std::cout << "TEST PASSED" << std::endl;
    else
        std::cout << "TEST FAILED" << std::endl;

    return (errors != 0);
}