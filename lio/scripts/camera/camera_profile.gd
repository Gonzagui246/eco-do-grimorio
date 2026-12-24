## Enquadramento da câmera para uma situação (exploração, foco, agachado...).
class_name CameraProfile
extends Resource

@export var distancia := 2.35          ## metros atrás do Lio
@export var altura := 1.56             ## altura do ponto que a câmera orbita
@export var ombro := 0.50              ## deslocamento para a direita (Lio fica à esquerda da tela)
@export var campo := 54.0              ## campo de visão vertical, em graus
@export var suavizacao := 5.0          ## rapidez da troca para este enquadramento
