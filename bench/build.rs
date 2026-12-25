fn main() {
    #[cfg(feature = "cuda")]
    {
        use std::{env, process::Command};
        let out = env::var("OUT_DIR").unwrap();
        let obj = format!("{out}/gpu.o");
        let cuda = env::var("CUDA_HOME").unwrap_or("/usr/local/cuda".into());
        assert!(Command::new(format!("{cuda}/bin/nvcc"))
            .args([
                "-O3",
                "-std=c++20",
                "-arch=native",
                "-Xcompiler=-fPIC",
                "-c",
                "gpu.cu",
                "-o",
                &obj
            ])
            .status()
            .unwrap()
            .success());
        println!("cargo:rerun-if-changed=gpu.cu");
        println!("cargo:rerun-if-env-changed=CUDA_HOME");
        assert!(Command::new("ar")
            .args(["crs", &format!("{out}/libgpu.a"), &obj])
            .status()
            .unwrap()
            .success());
        println!("cargo:rustc-link-search=native={out}");
        println!("cargo:rustc-link-lib=static=gpu");
        println!("cargo:rustc-link-search=native={cuda}/lib64");
        println!("cargo:rustc-link-lib=cudart");
        println!("cargo:rustc-link-lib=stdc++");
    }
}
