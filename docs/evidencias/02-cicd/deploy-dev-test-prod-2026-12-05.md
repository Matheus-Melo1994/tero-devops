# Despliegue continuo Dev → Test → Prod (05/12/2026)

Ejecución completa de `.github/workflows/deploy.yml` hasta Prod, sobre la cuenta de AWS Academy del
segundo curso (los tres ambientes se habían destruido el 02/12; ver `deploy-dev-test-2026-12-01.md`).

- Run: https://github.com/Matheus-Melo1994/tero-devops/actions/runs/47545845373
- Disparo: manual (`workflow_dispatch`) con el SHA de `main` `bfbecbd97b856f6b62f83153ec1e532a9f7a08cb`, cuyo CI terminó en verde.
- Misma imagen en los tres ambientes: los seis digests de GHCR copiados a ECR sin reconstruir
  (listados en `deploy-dev-test-2026-12-01.md`).
- Cuenta de AWS: omitida (`<cuenta>`; tapada también en las capturas).
- Capturas: [`deploy-8-dev-test-prod-verde.png`](deploy-8-dev-test-prod-verde.png) (resumen del run: los cinco
  jobs en verde) y [`deploy-8-prod-servicios-2-2.png`](deploy-8-prod-servicios-2-2.png) (gate de Prod con los
  seis servicios en `COMPLETED 2/2`).

## Jobs

| Job | Resultado | Inicio (UTC) | Fin (UTC) |
|---|---|---|---|
| Imagen aprobada por CI | success | 05/12 17:06:17 | 17:06:37 |
| Copiar a ECR sin reconstruir | success (las imágenes ya estaban, mismo digest) | 17:06:40 | 17:06:53 |
| dev / Desplegar dev | success | 17:06:56 | 17:18:12 |
| test / Desplegar test | success | 17:18:15 | 17:29:26 |
| prod / Desplegar prod (intento 1) | **failure** en el gate de servicios | 17:51:10 | 18:10:03 |
| prod / Desplegar prod (intento 2) | success | 18:13:03 | 18:13:55 |

Prod esperó la aprobación manual del environment `prod` (revisores requeridos) entre 17:29 y 17:51, y
de nuevo antes del intento 2.

## Dev y Test

En cada uno, `terraform apply`: **88 recursos creados**; los seis servicios con la imagen de `bfbecbd` en
`rollout=COMPLETED 1/1`; chequeo sintético `all_passed: true` (ui-health, catalog-products y admin-panel
con 200).

## Prod

Configuración de producción (`environments/prod.tfvars`): 2 tareas por servicio en dos zonas, RDS
Multi-AZ, backups de 7 días y protección de borrado (verificado en AWS: `MultiAZ=True`,
`DeletionProtection=True`, `BackupRetentionPeriod=7`).

### Intento 1: falla del gate

`terraform apply`: **88 recursos creados**. El gate "Servicios estables con este SHA" falló:

```
admin: <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-admin:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 2/2
carts: <cuenta>.dkr.ecr.us-east-1.amazonaws.com/tero-cart:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=IN_PROGRESS 2/2
Error: carts no completó el despliegue
```

Diagnóstico: `aws ecs wait services-stable` termina cuando `runningCount = desiredCount`, pero ECS
pasa el rollout a `COMPLETED` recién cuando las tareas nuevas superan los health checks del ALB. Los
eventos del servicio muestran las dos tareas de carts iniciadas a las 15:08 (hora local),
registradas en el target group a las 15:09 y `deployment completed` a las 15:10:00, un minuto
después de que el gate leyó el estado. No hubo tareas detenidas ni rollback. En Dev y Test (una tarea
por servicio) el rollout cerraba antes y la carrera no aparecía.

Corrección: commit `fix(ci): esperar a que el rollout de ECS termine antes del gate de deploy`, que
consulta el estado cada 15 s hasta que sale de `IN_PROGRESS` (máximo 10 minutos por servicio).
Probado con un `aws` simulado: completa tras dos consultas → pasa; nunca completa → falla; `FAILED` → falla.

### Intento 2: re-ejecución del job

Se re-ejecutó solo el job de Prod (con nueva aprobación). `terraform plan`: sin cambios. Gate:

```
admin:    ...tero-admin:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 2/2
carts:    ...tero-cart:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 2/2
catalog:  ...tero-catalog:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 2/2
checkout: ...tero-checkout:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 2/2
orders:   ...tero-orders:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 2/2
ui:       ...tero-ui:bfbecbd97b856f6b62f83153ec1e532a9f7a08cb rollout=COMPLETED 2/2
```

```json
{
  "environment": "prod",
  "all_passed": true,
  "results": [
    { "check": "ui-health",        "success": true, "status": 200, "latency_ms": 26.5, "error_type": null },
    { "check": "catalog-products", "success": true, "status": 200, "latency_ms": 31.9, "error_type": null },
    { "check": "admin-panel",      "success": true, "status": 200, "latency_ms": 25.1, "error_type": null }
  ]
}
```

## Baja de los ambientes

Para no consumir el saldo del curso, los tres ambientes se destruyeron con Terraform después de la
verificación (mismos `-target` que `infra/README.md`). En Test y Prod antes se aplicaron, solo para
la baja, `db_skip_final_snapshot=true` y `secret_recovery_window_days=0`, y en Prod además
`db_deletion_protection=false` (cambios en el lugar, sin recrear nada).
