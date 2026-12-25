
#include "coprocessor.hpp"
#include <hls_math.h>

/* Función TOP */
res_data_t coprocessor_main(
    bool writeX,
    bool writeY,
    addr_t addr,
    data_t x_in,
    data_t y_in,
    int op_code)
{

    static data_t x[N];
    static data_t y[N];

    //#pragma HLS ARRAY_RESHAPE variable=x cyclic factor=128 dim=1
    //#pragma HLS ARRAY_RESHAPE variable=y cyclic factor=128 dim=1
    #pragma HLS ARRAY_PARTITION variable=x cyclic factor=128 dim=1
    #pragma HLS ARRAY_PARTITION variable=y cyclic factor=128 dim=1
    #pragma HLS BIND_STORAGE variable=x type=ram_2p impl=auto
    #pragma HLS BIND_STORAGE variable=y type=ram_2p impl=auto

    res_data_t temp = 0;
    res_data_t result;

    if (writeX){
        x[addr] = x_in;
        return 0;
    }
    else if (writeY){
        y[addr] = y_in;
        return 0;
    } 

    else {
        SIMPLE_LOOP: for (int i = 0; i < N; ++i) {
            #pragma HLS PIPELINE II=1
            #pragma HLS UNROLL factor=256
            data_t a = 0;
            data_t b = 0;

            if (op_code == 7) {
                data_t diff = x[i] - y[i];
                a = diff;
                b = diff;
            } else if (op_code == 8) {
                a = x[i];
                b = y[i];
            }
            temp += (res_data_t)a * (res_data_t)b;
}
           
        if(op_code == 7)
            result = hls::sqrt(temp);
        else
            result = temp;
        return result;
    }
       
} 