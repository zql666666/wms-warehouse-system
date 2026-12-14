package com.example.wms_module.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.example.wms_module.entity.ThreadJob;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import java.util.List;

@Mapper
public interface ThreadJobMapper extends BaseMapper<ThreadJob> {

    /**
     * 查询已逻辑删除的线程。
     * 走原生 SQL 绕过 @TableLogic 自动追加的 deleted=0 条件。
     */
    @Select("SELECT * FROM wms_thread_job WHERE deleted = 1 ORDER BY id ASC")
    List<ThreadJob> selectDeleted();

    /**
     * 按 job_key 查询，忽略逻辑删除状态（用于唯一性校验与恢复）。
     */
    @Select("SELECT * FROM wms_thread_job WHERE job_key = #{jobKey} LIMIT 1")
    ThreadJob selectByKeyIgnoreLogic(@Param("jobKey") String jobKey);

    /**
     * 物理删除（绕过逻辑删除），用于标识复用：唯一索引 uk_job_key 在逻辑删除后仍占用键值。
     */
    @Delete("DELETE FROM wms_thread_job WHERE id = #{id}")
    int deletePhysically(@Param("id") Long id);

    /**
     * 恢复被逻辑删除的线程。
     * 走原生 SQL 绕过 @TableLogic 自动追加的 deleted=0 条件。
     */
    @Update("UPDATE wms_thread_job SET deleted = 0, status = 'STOPPED', enabled = 0, pid = NULL, "
            + "update_by = #{updateBy}, update_time = NOW() WHERE job_key = #{jobKey} AND deleted = 1")
    int restore(@Param("jobKey") String jobKey, @Param("updateBy") String updateBy);
}
