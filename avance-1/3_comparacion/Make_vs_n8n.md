**Comparación Make vs n8n – Proyecto de reclamos de proveedores de
Calbuco**

Para automatizar la gestión de reclamos de Calbuco comparamos Make y n8n
considerando cuatro criterios. Privacidad y control: Make opera
principalmente en la nube, mientras que n8n permite autoalojarse y tener
mayor control sobre los datos, aunque las consultas a servicios externos
de IA requieren medidas de protección y minimización de la información
enviada (favorece a n8n). Costos: Make cobra por créditos según el plan
contratado, y el consumo aumenta con cada operación; n8n Community no
tiene costo de licencia, pero requiere un servidor y mantenimiento
(favorece a n8n, con costo de operación). Flexibilidad técnica: Make
ofrece módulos preconfigurados y una curva de aprendizaje más corta; n8n
permite utilizar expresiones, código y gestionar errores mediante
códigos HTTP (favorece a n8n). Factibilidad legal: Make requiere revisar
sus condiciones de tratamiento de datos y las transferencias
internacionales; n8n permite gestionar directamente el almacenamiento y
tratamiento de los datos mediante el autoalojamiento, aunque la
organización debe asumir la responsabilidad de la seguridad y el
cumplimiento normativo.

**Recomendamos n8n.** El supuesto de esta elección es que Calbuco cuenta
con alguien de TI que mantendrá el servidor Docker (actualizaciones,
respaldos y credenciales); si no fuera así, convendría n8n Cloud.

| **Criterio**         | **Make**                                                                                                                                          | **n8n**                                                                                                                                                                                                                                                                                              |
|----------------------|---------------------------------------------------------------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Privacidad y control | Opera principalmente en la nube, por lo que el almacenamiento y procesamiento de datos dependen de su infraestructura.                            | Permite el autoalojamiento, entregando mayor control sobre el almacenamiento y procesamiento de los datos. Sin embargo, la información enviada a servicios externos de IA, como Groq, sale de la infraestructura local, por lo que se deben aplicar controles de privacidad y minimización de datos. |
| Costos               | Utiliza un modelo de créditos según el plan contratado; el consumo aumenta con las operaciones realizadas.                                        | Community Edition no tiene costo de licencia, pero requiere infraestructura, configuración y mantenimiento.                                                                                                                                                                                          |
| Flexibilidad técnica | Ofrece módulos preconfigurados y herramientas visuales que facilitan la creación de flujos de trabajo.                                            | Permite utilizar JavaScript, expresiones, APIs y nodos personalizados para desarrollar flujos más flexibles.                                                                                                                                                                                         |
| Factibilidad legal   | Requiere revisar las condiciones de tratamiento de datos, las políticas de privacidad y las transferencias internacionales asociadas al servicio. | Permite gestionar directamente el almacenamiento y tratamiento de datos mediante el auto alojamiento; sin embargo, la organización debe hacerse cargo tanto de la infraestructura, continuidad operativa, seguridad y del cumplimiento normativo.                                                    |
