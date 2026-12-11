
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
        SIMPLE_LOOP : for (int i = 0; i < N; ++i)
        {            
            switch (op_code){
                case 7:
                {
                    data_t diff = x[i] - y[i];
                    temp += diff * diff;
                    break;
                }
                case 8:
                    temp += x[i] * y[i];
                    break;
            }
	    }
           
        if(op_code == 7)
            result = hls::sqrt(temp);
        else
            result = temp;
        return result;
    }
       
}