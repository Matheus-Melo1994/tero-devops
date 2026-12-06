# Deploy #9: despliegue automático tras el merge, hasta Prod (05/12/2026)

Complementa `deploy-dev-test-prod-2026-12-05.md` (Deploy #8, disparado a mano). El #9 lo disparó el
pipeline solo, al terminar en verde el CI del merge de la PR #72 en `main`. Es además la primera
ejecución en Prod del gate corregido.

- Run: https://github.com/Matheus-Melo1994/tero-devops/actions/runs/47563343344
- Disparo: `workflow_run` (CI de `main` terminado en verde), SHA `2663517c364873cb4ba25a9b64f5714b7b3eceab`.
- Cuenta de AWS: omitida (`<cuenta>`).

## Intentos

| Intento | Job | Resultado | Inicio (UTC) | Fin (UTC) |
|---|---|---|---|---|
| 1 | Imagen aprobada por CI | success | 05/12 20:05:36 | 20:05:51 |
| 1 | Copiar a ECR sin reconstruir | success | 20:05:54 | 20:06:41 |
| 1 | dev / Desplegar dev | success | 20:06:44 | 20:17:59 |
| 1 | test / Desplegar test | success | 20:18:02 | 20:29:03 |
| 1 | prod / Desplegar prod | **cancelled** | 20:29:03 | 20:29:34 |
| 2 | prod / Desplegar prod | success | 21:46:41 | 22:05:10 |

En el intento 1, Prod se canceló mientras esperaba la aprobación, para no dejar el ambiente consumiendo
saldo del curso. Dev y Test se destruyeron después. En el intento 2 se re-ejecutó solo el job cancelado
(**Re-run failed jobs**) con las credenciales vigentes del lab, y se aprobó en el environment `prod`
(revisores requeridos). GitHub reutiliza los resultados de los jobs que ya habían terminado bien, así que
la imagen y los digests son los del intento 1.

## Prod (intento 2)

`terraform plan`: 88 para crear (el ambiente estaba destruido). `terraform apply`: **88 recursos creados**
(21:47 → 22:03).

Gate "Servicios estables con este SHA". Empezó a las 22:03:11 y los seis servicios quedaron completos a
las 22:05:06; ya no se cortó con un rollout en curso, como en el intento 1 del Deploy #8:

```
admin:    <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-admin:2663517c364873cb4ba25a9b64f5714b7b3eceab rollout=COMPLETED 2/2
carts:    <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-cart:2663517c364873cb4ba25a9b64f5714b7b3eceab rollout=COMPLETED 2/2
catalog:  <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-catalog:2663517c364873cb4ba25a9b64f5714b7b3eceab rollout=COMPLETED 2/2
checkout: <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-checkout:2663517c364873cb4ba25a9b64f5714b7b3eceab rollout=COMPLETED 2/2
orders:   <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-orders:2663517c364873cb4ba25a9b64f5714b7b3eceab rollout=COMPLETED 2/2
ui:       <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-ui:2663517c364873cb4ba25a9b64f5714b7b3eceab rollout=COMPLETED 2/2
```

Chequeo sintético contra el ALB:

```json
{
  "environment": "prod",
  "all_passed": true,
  "results": [
    { "check": "ui-health",        "success": true, "status": 200, "latency_ms": 53.2, "error_type": null },
    { "check": "catalog-products", "success": true, "status": 200, "latency_ms": 44.1, "error_type": null },
    { "check": "admin-panel",      "success": true, "status": 200, "latency_ms": 15.7, "error_type": null }
  ]
}
```

Con este ambiente se tomaron las capturas de observabilidad de `docs/evidencias/08-observabilidad/`.
Después se destruyó con Terraform, igual que en el Deploy #8.
