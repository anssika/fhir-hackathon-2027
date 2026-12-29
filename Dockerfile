# EDITION KNOB (edition-agnostic): set IRIS_IMAGE to your edition's tag
#ARG IRIS_IMAGE=containers.intersystems.com/intersystems/iris:2026.3
ARG IRIS_IMAGE=containers.intersystems.com/intersystems/irishealth:2026.3
#ARG IRIS_IMAGE=containers.intersystems.com/intersystems/iris-community:2026.3
#ARG IRIS_IMAGE=containers.intersystems.com/intersystems/irishealth-community:2026.3
FROM ${IRIS_IMAGE}

WORKDIR /opt/fhir-hackathon-2027

# CUSTOMIZE: set your timezone (EET-2 = Finland time, EET-3 = Finland summer time).
ENV TZ=EET-2

# Copy build-phase files.
COPY build/ /opt/fhir-hackathon-2027/build/

# Copy application source code.
COPY src/ /opt/fhir-hackathon-2027/src/

# Databases/namespaces to create as IRIS starts (merged into the CPF).
ENV ISC_CPF_MERGE_FILE=/opt/fhir-hackathon-2027/build/build.cpf

# Build phase: start IRIS, merge the CPF, run the build script, then stop.

# Plain version (no BuildKit secret support) — equivalent when no key is supplied:

#RUN iris start IRIS && \
#    ./build/build.sh && \
#    iris stop IRIS quietly

RUN --mount=type=secret,id=iris_key,target=/usr/irissys/mgr/iris.key \
	iris start IRIS && \
	./build/build.sh && \
	iris stop IRIS quietly