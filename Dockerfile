FROM python:3.12-alpine
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1 PORT=8080 PILOT_DB=/data/data.db MED_SOURCE=/data/medical_knowledge.db
WORKDIR /app
COPY requirements.txt* gunicorn*.whl* ./
RUN if ls gunicorn*.whl >/dev/null 2>&1; then export PIP_NO_INDEX=1; fi; pip install --no-cache-dir --find-links=. --require-hashes -r requirements.txt && mkdir -p /data && chown 10001:10001 /data && chmod 700 /data
COPY --chmod=0444 server.py knowledge.py editor.py cloud.py permissions_api.py import_references.py heart_faq.py cardio_library.py cardio_data_conditions.py cardio_data_medicines.py cardio_data_interactions.py cardio_data_interactions2.py cardio_data_sideeffects.py ./
ENV PILOT_DEMO_SIGNUP=1
ENV PILOT_WEB_ORIGIN=https://ai-medsmarter.apps.teh11.abrhapaas.com
COPY web/ /app/web/
ENV GUNICORN_CMD_ARGS=--no-control-socket
COPY --chmod=0444 mount_init.py /app/mount_init.py
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s CMD python -c "import os,urllib.request;urllib.request.urlopen('http://127.0.0.1:'+os.getenv('PORT','8080')+'/healthz',timeout=3)"
CMD ["python","mount_init.py"]
