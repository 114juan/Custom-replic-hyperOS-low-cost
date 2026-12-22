// Cambia el fondo de pantalla fundiendo el anterior con el nuevo
#pragma once
#include <functional>
void conFundido(std::function<void()> cambia);   // cambia: lo que hace que xfdesktop pinte otro fondo. Se llama en el hilo de la ventana
