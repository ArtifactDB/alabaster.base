#include "Rcpp.h"
#include "H5Cpp.h"

#include "utils.h"
#include "VlenReclaimer.h"
#include "cast_to_double.h"
#include "extract_dimensions.h"

#include <cstddef>
#include <algorithm>
#include <cstdint>

template<typename Integer_>
Rcpp::NumericVector read_integer_scalar_dataset_as_double(H5::DataSet& handle, const H5::PredType& dtype) {
    Integer_ tmp;
    handle.read(&tmp, dtype);
    Rcpp::NumericVector dvec(1);
    dvec[0] = cast_to_double(tmp);
    return dvec;
}

template<typename Size_, typename Sign_>
Rcpp::NumericVector read_integer_scalar_dataset_as_double(H5::DataSet& handle, Size_ dsize, Sign_ dsign){
    if (dsize == 4 && dsign == H5T_SGN_NONE) {
        return read_integer_scalar_dataset_as_double<std::uint32_t>(handle, H5::PredType::NATIVE_UINT32);
    } else if (dsize <= 8 && dsign == H5T_SGN_2) {
        return read_integer_scalar_dataset_as_double<std::int64_t>(handle, H5::PredType::NATIVE_INT64);
    } else if (dsize <= 8 && dsign == H5T_SGN_NONE) {
        return read_integer_scalar_dataset_as_double<std::uint64_t>(handle, H5::PredType::NATIVE_UINT64);
    } else {
        throw std::runtime_error("unsupported HDF5 integer type");
    }
}

template<typename Integer_>
Rcpp::NumericVector read_integer_1d_dataset_as_double(H5::DataSet& handle, hsize_t len, const H5::PredType& dtype, const std::vector<hsize_t>& dims, int mock_chunk_size) {
    auto dvec = sanisizer::create<Rcpp::NumericVector>(len);
    if (len) {
        // protect extract_chunk_dimensions() from having to consider zero-length extents.
        return dvec; 
    }
    auto dptr = static_cast<double*>(dvec.begin());

    H5::StrType stype(handle);
    auto chunkdims = extract_chunk_dimensions(handle.getCreatePlist(), dims, sanisizer::cast<hsize_t>(mock_chunk_size));
    const auto chunklen = chunkdims[0]; // this vector had better be length 1!
    H5::DataSpace file_space(1, &len);
    H5::DataSpace mem_space;

    hsize_t counter = 0;
    auto tmpvec = sanisizer::create<std::vector<Integer_> >(chunklen);
    while (counter < len) {
        const hsize_t curlen = sanisizer::min(len - counter, chunklen);
        mem_space.setExtentSimple(1, &curlen);
        mem_space.selectAll();
        file_space.selectHyperslab(H5S_SELECT_SET, &curlen, &counter);
        handle.read(tmpvec.data(), dtype, mem_space, file_space);
        cast_to_double(tmpvec, dptr);
    }

    return dvec;
}

template<typename Size_, typename Sign_>
Rcpp::NumericVector read_integer_1d_dataset_as_double(H5::DataSet& handle, hsize_t len, Size_ dsize, Sign_ dsign, const std::vector<hsize_t>& dims, int mock_chunk_size) {
    if (dsize == 4 && dsign == H5T_SGN_NONE) {
        return read_integer_1d_dataset_as_double<std::uint32_t>(handle, len, H5::PredType::NATIVE_UINT32, dims, mock_chunk_size);
    } else if (dsize <= 8 && dsign == H5T_SGN_2) {
        return read_integer_1d_dataset_as_double<std::int64_t>(handle, len, H5::PredType::NATIVE_INT64, dims, mock_chunk_size);
    } else if (dsize <= 8 && dsign == H5T_SGN_NONE) {
        return read_integer_1d_dataset_as_double<std::uint64_t>(handle, len, H5::PredType::NATIVE_UINT64, dims, mock_chunk_size);
    } else {
        throw std::runtime_error("unsupported HDF5 integer type");
    }
}

template<typename Integer_>
Rcpp::NumericVector read_integer_dataset_as_double_test(H5::DataSet& handle, hsize_t len, const H5::PredType& dtype) {
    auto dvec = sanisizer::create<Rcpp::NumericVector>(len);
    auto dptr = static_cast<double*>(dvec.begin());
    auto tmpvec = sanisizer::create<std::vector<Integer_> >(len);
    handle.read(tmpvec.data(), dtype);
    cast_to_double(tmpvec, dptr);
    return dvec;
}

template<typename Size_, typename Sign_>
Rcpp::NumericVector read_integer_dataset_as_double_test(H5::DataSet& handle, hsize_t len, Size_ dsize, Sign_ dsign) {
    if (dsize == 4 && dsign == H5T_SGN_NONE) {
        return read_integer_dataset_as_double_test<std::uint32_t>(handle, len, H5::PredType::NATIVE_UINT32);
    } else if (dsize <= 8 && dsign == H5T_SGN_2) {
        return read_integer_dataset_as_double_test<std::int64_t>(handle, len, H5::PredType::NATIVE_INT64);
    } else if (dsize <= 8 && dsign == H5T_SGN_NONE) {
        return read_integer_dataset_as_double_test<std::uint64_t>(handle, len, H5::PredType::NATIVE_UINT64);
    } else {
        throw std::runtime_error("unsupported HDF5 integer type");
    }
}

/**************************************************/

Rcpp::StringVector read_string_scalar_dataset(H5::DataSet& handle) {
    Rcpp::StringVector svec(1);
    H5::StrType stype(handle);
    const auto enc = (stype.getCset() == H5T_CSET_ASCII ? CE_ANY : CE_UTF8);

    // TODO: replace with ritsuko's read_scalar_string functions.
    H5::DataSpace dest(H5S_SCALAR);
    if (stype.isVariableStr()) {
        std::vector<const char*> block_ptrs(1);
        handle.read(block_ptrs.data(), stype, dest);
        VlenReclaimer rclm(block_ptrs.data(), stype, dest);
        svec[0] = Rcpp::String(block_ptrs[0], enc);
    } else {
        const auto elsize = stype.getSize();
        std::vector<char> block_buffer(sanisizer::sum<typename std::vector<char>::size_type>(elsize, 1));
        handle.read(block_buffer.data(), stype, dest);
        svec[0] = Rcpp::String(block_buffer.data(), enc);
    }
    return svec;
}

Rcpp::StringVector read_string_1d_dataset(H5::DataSet& handle, hsize_t len, const std::vector<hsize_t>& dims, int mock_chunk_size) {
    auto svec = sanisizer::create<Rcpp::StringVector>(len);
    if (len == 0) {
        return svec; // protect extract_chunk_dimensions() from considering zero-length extents.
    }

    H5::StrType stype(handle);
    auto chunkdims = extract_chunk_dimensions(handle.getCreatePlist(), dims, sanisizer::cast<hsize_t>(mock_chunk_size));
    const auto chunklen = chunkdims[0]; // this vector had better be length 1!
    H5::DataSpace file_space(1, &len);
    H5::DataSpace mem_space;

    const auto enc = (stype.getCset() == H5T_CSET_ASCII ? CE_ANY : CE_UTF8);

    // TODO: replace with ritsuko's Stream1dStringDataset.
    if (stype.isVariableStr()) {
        auto block_ptrs = sanisizer::create<std::vector<const char*> >(chunklen);
        auto block_strs = sanisizer::create<std::vector<Rcpp::String> >(chunklen);
        hsize_t counter = 0;
        while (counter < len) {
            const hsize_t curlen = sanisizer::min(len - counter, chunklen);
            mem_space.setExtentSimple(1, &curlen);
            mem_space.selectAll();
            file_space.selectHyperslab(H5S_SELECT_SET, &curlen, &counter);
            handle.read(block_ptrs.data(), stype, mem_space, file_space);
            [[maybe_unused]] VlenReclaimer deleter(block_ptrs.data(), stype, mem_space);
            for (I<decltype(curlen)> i = 0; i < curlen; ++i) {
                svec[i + counter] = Rcpp::String(block_ptrs[i], enc);
            }
            counter += curlen;
        }

    } else {
        const auto elsize = stype.getSize();
        std::vector<char> block_buffer(sanisizer::product<typename std::vector<char>::size_type>(chunklen, elsize));
        std::vector<char> tmp_buffer(sanisizer::sum<typename std::vector<char>::size_type>(elsize, 1));
        hsize_t counter = 0;
        while (counter < len) {
            const hsize_t curlen = sanisizer::min(len - counter, chunklen);
            mem_space.setExtentSimple(1, &curlen);
            mem_space.selectAll();
            file_space.selectHyperslab(H5S_SELECT_SET, &curlen, &counter);
            handle.read(block_buffer.data(), stype, mem_space, file_space);
            for (I<decltype(curlen)> i = 0; i < curlen; ++i) {
                std::copy_n(
                    block_buffer.data() + sanisizer::product_unsafe<std::size_t>(i, elsize),
                    elsize,
                    tmp_buffer.begin()
                );
                svec[i + counter] = Rcpp::String(tmp_buffer.data(), enc);
            }
            counter += curlen;
        }
    }

    return svec;
}

Rcpp::StringVector read_string_dataset_test(H5::DataSet& handle, hsize_t len) {
    H5::StrType stype(handle);
    auto output = sanisizer::create<Rcpp::StringVector>(len);
    const auto enc = (stype.getCset() == H5T_CSET_ASCII ? CE_ANY : CE_UTF8);
    auto svec = sanisizer::create<Rcpp::StringVector>(len);
    H5::DataSpace file_space(1, &len);

    if (stype.isVariableStr()) {
        auto block_ptrs = sanisizer::create<std::vector<const char*> >(len);
        handle.read(block_ptrs.data(), stype);
        [[maybe_unused]] VlenReclaimer deleter(block_ptrs.data(), stype, file_space);
        for (I<decltype(len)> i = 0; i < len; ++i) {
            svec[i] = Rcpp::String(block_ptrs[i], enc);
        }

    } else {
        const auto elsize = stype.getSize();
        std::vector<char> block_buffer(sanisizer::product<typename std::vector<char>::size_type>(len, elsize));
        std::vector<char> tmp_buffer(sanisizer::sum<typename std::vector<char>::size_type>(elsize, 1));
        handle.read(block_buffer.data(), stype);
        for (I<decltype(len)> i = 0; i < len; ++i) {
            std::copy_n(
                block_buffer.data() + sanisizer::product_unsafe<std::size_t>(i, elsize),
                elsize,
                tmp_buffer.begin()
            );
            svec[i] = Rcpp::String(tmp_buffer.data(), enc);
        }
    }

    return svec;
}

/**************************************************/

//[[Rcpp::export(rng=false)]]
Rcpp::List h5_read_dataset(Rcpp::RObject dptr, bool test_read_full, int mock_chunk_size) {
    auto& dhandle = extract_dataset(dptr);

    auto dspace = dhandle.getSpace();
    std::vector<hsize_t> dims;
    const auto ndims = dspace.getSimpleExtentNdims();
    if (ndims) {
        sanisizer::resize(dims, ndims);
        dspace.getSimpleExtentDims(dims.data());
    }

    auto dtype = dhandle.getDataType();
    auto dclass = dtype.getClass();

    Rcpp::List output;
    output["dims"] = report_dimensions(dims);
    const auto len = dimprod<R_xlen_t>(dims); // defaults to length 1 if scalar, i.e., ndims == 0.

    if (dclass == H5T_INTEGER) {
        H5::IntType itype(dhandle); 
        auto dsize = itype.getSize();
        auto dsign = itype.getSign(); 

        if (dsize < 4 || (dsize == 4 && dsign == H5T_SGN_2)) {
            auto ivec = sanisizer::create<Rcpp::IntegerVector>(len);
            dhandle.read(static_cast<int*>(ivec.begin()), H5::PredType::NATIVE_INT);
            output["value"] = ivec;

        } else {
            // If it's too large for a 32-bit integer, we try to convert it to double-precision.
            if (test_read_full) {
                output["value"] = read_integer_dataset_as_double_test(dhandle, len, dsize, dsign);
            } else if (ndims == 1) {
                output["value"] = read_integer_1d_dataset_as_double(dhandle, len, dsize, dsign, dims, mock_chunk_size);
            } else if (ndims == 0) {
                output["value"] = read_integer_scalar_dataset_as_double(dhandle, dsize, dsign);
            } else {
                // TODO: implement this with ritsuko's new IterateChunks class.
                throw std::runtime_error("only 1-dimensional or scalar datasets are currently supported");
            }
        }

    } else if (dclass == H5T_FLOAT) {
        auto dvec = sanisizer::create<Rcpp::NumericVector>(len);
        dhandle.read(static_cast<double*>(dvec.begin()), H5::PredType::NATIVE_DOUBLE);
        output["value"] = dvec;

    } else if (dclass == H5T_STRING) {
        H5::StrType stype(dhandle);
        const auto enc = (stype.getCset() == H5T_CSET_ASCII ? CE_ANY : CE_UTF8);
        auto svec = sanisizer::create<Rcpp::StringVector>(len);

        if (test_read_full) {
            output["value"] = read_string_dataset_test(dhandle, len);
        } else if (ndims == 1) {
            output["value"] = read_string_1d_dataset(dhandle, len, dims, mock_chunk_size);
        } else if (ndims == 0) {
            output["value"] = read_string_scalar_dataset(dhandle);
        } else {
            // TODO: implement this with ritsuko's new IterateChunks class.
            throw std::runtime_error("only 1-dimensional or scalar datasets are currently supported");
        }

    } else {
        throw std::runtime_error("unsupported vector type");
    }

    return output;
}
