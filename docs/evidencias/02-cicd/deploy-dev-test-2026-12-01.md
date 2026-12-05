# Despliegue continuo Dev → Test (01/12/2026)

Primera ejecución completa de `.github/workflows/deploy.yml` sobre una cuenta de AWS Academy nueva
(estado de Terraform vacío; bucket de estado, tabla de lock y repositorios ECR creados según `infra/README.md`).

- Run: https://github.com/Matheus-Melo1994/tero-devops/actions/runs/46772810678
- Disparo: manual (`workflow_dispatch`) con el SHA de `main` `bfbecbd97b856f6b62f83153ec1e532a9f7a08cb`, cuyo CI terminó en verde.
- Cuenta de AWS: omitida (`<cuenta>`).

## Jobs

| Job | Resultado | Inicio (UTC) | Fin (UTC) |
|---|---|---|---|
| Imagen aprobada por CI | success | 01/12 23:45:53 | 23:46:11 |
| Copiar a ECR sin reconstruir | success | 23:46:14 | 23:46:41 |
| dev / Desplegar dev | success | 23:46:45 | 23:57:54 |
| test / Desplegar test | success | 23:57:58 | 02/12 00:09:02 |
| prod / Desplegar prod | cancelado | quedó esperando la aprobación del environment `prod` | 02/12 20:22:05 |

Prod no se aprobó: las credenciales temporales del lab vencieron antes y el saldo del curso no alcanzaba
para mantener tres ambientes. El run se canceló a propósito; el gate de aprobación manual funcionó
(el job no arrancó sin revisión).

## Imágenes promovidas (mismo digest que GHCR)

| Servicio | Digest |
|---|---|
| admin | `sha256:958fea61936baae72304b54fe45a2e398e221bd7f8a721bf0b800afa943cf1f0` |
| cart | `sha256:21444fd1b91297ec892ed420d20a31bb06d925dd5ce87f8c5e1b4343ac1f1c52` |
| catalog | `sha256:9b5b993605125e377751fb62ea55dde00a65cf76728b5377422c36593254f802` |
| checkout | `sha256:4afef74f42f58ba77b3074017c7d4c999761f5d11e804c4e4b7120983eacada6` |
| orders | `sha256:d1f52b15214515619331708dc8f45ca26b2c9c78cd26bce6c2890139cebb02d3` |
| ui | `sha256:0d03ce15953dc055c068ffd2e8bf59f03d4e0df204d813b1643ff1ea338f85db` |

## Dev

`terraform apply`: **88 recursos creados**, 0 cambiados, 0 destruidos.

Gate "Servicios estables con este SHA":

```
admin:    <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-admin:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
carts:    <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-cart:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
catalog:  <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-catalog:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
checkout: <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-checkout:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
orders:   <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-orders:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
ui:       <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-ui:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
```

Gate "Chequeo sintético contra el ALB" (Lambda):

```json
{
  "environment": "dev",
  "all_passed": true,
  "results": [
    { "check": "ui-health",        "success": true, "status": 200, "latency_ms": 27.7, "error_type": null },
    { "check": "catalog-products", "success": true, "status": 200, "latency_ms": 53.9, "error_type": null },
    { "check": "admin-panel",      "success": true, "status": 200, "latency_ms": 19.1, "error_type": null }
  ]
}
```

## Test

Arrancó solo después de que Dev pasara sus dos gates. `terraform apply`: **88 recursos creados**, 0 cambiados, 0 destruidos.

```
admin:    <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-admin:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
carts:    <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-cart:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
catalog:  <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-catalog:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
checkout: <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-checkout:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
orders:   <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-orders:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
ui:       <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-ui:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 1/1
```

```json
{
  "environment": "test",
  "all_passed": true,
  "results": [
    { "check": "ui-health",        "success": true, "status": 200, "latency_ms": 13.5, "error_type": null },
    { "check": "catalog-products", "success": true, "status": 200, "latency_ms": 37.4, "error_type": null },
    { "check": "admin-panel",      "success": true, "status": 200, "latency_ms": 18.5, "error_type": null }
  ]
}
```

## Baja de los ambientes (02/12/2026)

Para no consumir el saldo del curso, Dev y Test se destruyeron con los mismos `-target` de `infra/README.md`
(`module.observability`, `module.ecs`, `module.data`, `module.network`): **88 recursos destruidos en cada uno**.
En Test antes se aplicó `db_skip_final_snapshot=true` y `secret_recovery_window_days=0` (4 cambios en el
lugar), para no dejar un snapshot que se cobre por mes ni secretos programados para borrarse que impidan
volver a crear el ambiente con los mismos nombres.

Se conservan el bucket del estado, la tabla de lock y los seis repositorios ECR con la imagen de
`bfbecbd`: volver a levantar cualquier ambiente es ejecutar `deploy.yml` con ese SHA.

Revisión posterior de la cuenta: sin clusters ECS ni tareas, RDS, snapshots manuales, ElastiCache,
NAT, IPs elásticas, load balancers, instancias EC2, volúmenes EBS, VPCs propias, secretos, alarmas
ni dashboards. Las funciones Lambda y reglas de EventBridge que quedan son las propias del Learner Lab.

## Causa de las fallas anteriores (19/11 y 27/11)

Las seis ejecuciones previas de `deploy.yml` fallaron en "Copiar a ECR sin reconstruir" con
`Credentials could not be loaded`: no estaban cargados los secretos `AWS_*` en GitHub. Además, el
environment `dev` tenía la variable mal escrita (`TF_STATE_BUCKE`), que habría hecho fallar el `init`
de Dev. Se corrigieron ambas cosas antes de esta ejecución.
