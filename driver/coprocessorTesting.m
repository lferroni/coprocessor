%% Configuracion de entorno global
N_ELEMENTS=1024;  % define el numero de elementos de cada vector

% Configurar puerto serial
if exist('COM_port', 'var') && isvalid(COM_port)
    clear COM_port;
end
COM_port = serialport("COM4", 115200);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Para las pruebas dinamicas, se recomienda incluir el codigo en un loop que le permita probar varias iteraciones de operaciones

%Genera vectores A y B de 1024 elementos con numeros positivos 
%(puede adaptarse facilmente si usan negativos y positivos).
A=floor(rand(N_ELEMENTS,1)*512);
B=floor(rand(N_ELEMENTS,1)*512);

%Guarda vectores A y B (cada uno de una columna de 1024 filas) en un
%archivo de texto. Cada linea del archivo contiene un elemento.
h= fopen('VectorA.txt', 'w');
fprintf(h, '%i\n', A);
fclose(h);

h= fopen('VectorB.txt', 'w');
fprintf(h, '%i\n', B);
fclose(h);

% Calcula valores de referencia para las operaciones, realizadas en forma local en el host
euc_host = round(sqrt(sum((double(A) - double(B)).^2)));
dot_host = dot(A, B); % dot_host = sum(A.*B)
%% A partir de aca se realizan las operaciones por medio de comandos al coprocesador

% Los siguientes comandos son con formato tentativo. 
% Puede aplicar cambios menores para adaptarlos a su implementacion, lo cual debe quedar claramente documentado.
% En cualquier caso, debe incluir solo argumentos necesarios para cada operacion. 
% No aplique aca "parches de software" para cubrir deficiencias en el diseño de hardware.
% No se aceptarán comentarios del tipo: "hay que poner ese argumento porque sino no funciona", sin una justificacion adecuada.

%writeVec escribe un vector almacenado en un archivo de texto en la BRAM indicada por medio de la UART
write2dev('VectorA.txt','BRAMA',COM_port); 
write2dev('VectorB.txt','BRAMB',COM_port); 

euc_device = command2dev('eucDist', COM_port); %realiza el calculo de la distancia Euclideana entre dos vectores y envia el resultado por la UART
dot_device = command2dev('dotProd', COM_port); %realiza el calculo del producto punto entre dos vectores y envia el resultado por la UART
euc_hex = dec2hex(euc_device);
dot_hex = dec2hex(dot_device);
%% Validacion.
% Los resultados _diff deberian ser 0 (o cercanos, dependiendo de su
% decision de diseno en el diseno del coprocesador). Si no es 0, indique
% claramente por que en su informe.

euc_diff = euc_host - euc_device
dot_diff = dot_host - dot_device
display('revisar variables "hex" para comparar con los displays de la tarjeta')