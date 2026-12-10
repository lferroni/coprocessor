
#include "coprocessor.hpp"
#include <hls_math.h>

/* Función TOP */
res_data_t coprocessor_main(
    bool writeX,
    bool writeY,
    addr_t addr,
    data_t x_in,
    data_t y_in)
{

    static data_t x[N];
    static data_t y[N];
    res_data_t temp = 0;
    res_data_t root;

    //#pragma HLS ARRAY_PARTITION variable=x cyclic factor=4 dim=1
    //#pragma HLS ARRAY_PARTITION variable=y cyclic factor=4 dim=1
    
    //#pragma HLS BIND_STORAGE variable=x type=ram_t2p impl=bram
    //#pragma HLS BIND_STORAGE variable=y type=ram_t2p impl=bram
    
    #pragma HLS ARRAY_RESHAPE variable=x cyclic factor=4 dim=1
    #pragma HLS ARRAY_RESHAPE variable=y cyclic factor=4 dim=1

    #pragma HLS BIND_OP variable=temp op=add impl=dsp
    
    if (writeX){
        x[addr] = x_in;
        return 0;
    }
    else if (writeY){
        y[addr] = y_in;
        return 0;
    } 
    else {
        SIMPLE_LOOP : for (int i = 0; i < N; ++i)
        {            
            #pragma HLS PIPELINE II=5
            #pragma HLS UNROLL FACTOR=4
            temp += x[i] + y[i];
	    }   

        root = hls::sqrt(temp);
        return root;
    }
       
}