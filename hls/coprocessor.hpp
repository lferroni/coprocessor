/* Evita inclusion recursiva */
#pragma once /* NO CONFUNDIR CON PRAGMAS HLS. */

/* Contiene el tipo de dato de enteros de precision arbitraria */
#include "ap_int.h"


/* Tamano de cada vector */
#define N 1024
/* Ancho de bits  */
#define BITSIZE 10

// Compile-time calculation of ceil(log2(n))
constexpr int ceil_log2(int n)
{
    return (n <= 1) ? 0 : 1 + ceil_log2((n + 1) / 2);
}

// Address bit width (minimum of 1 bit)
#define ADDR_BITS ((N > 1) ? ceil_log2(N) : 1)


/* Tipo de dato para entradas */
typedef ap_int<BITSIZE> data_t;
/* Tipo de datos para salidas */
typedef ap_int<2 * BITSIZE + ADDR_BITS - 1> res_data_t;

typedef ap_uint<ADDR_BITS> addr_t;

/* Declaracion de funcion top */
res_data_t coprocessor_main(    bool writeX,
    bool writeY,
    addr_t addr,
    data_t x_in,
    data_t y_in,
    int op_code);